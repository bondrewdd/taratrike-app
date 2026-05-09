import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../../utils/app_theme.dart';
import '../../services/valhalla_service.dart';

class DriverActiveTripScreen extends StatefulWidget {
  final String tripId;
  final Map<String, dynamic> tripData;

  const DriverActiveTripScreen({
    Key? key,
    required this.tripId,
    required this.tripData,
  }) : super(key: key);

  @override
  State<DriverActiveTripScreen> createState() => _DriverActiveTripScreenState();
}

class _DriverActiveTripScreenState extends State<DriverActiveTripScreen> {
  final MapController _mapController = MapController();
  List<LatLng> _routePoints = [];
  bool _isLoadingRoute = true;
  bool _isUpdating = false;

  LatLng _driverLocation = const LatLng(13.9367, 121.6175);
  StreamSubscription<Position>? _locationSubscription;
  StreamSubscription<DocumentSnapshot>? _tripSubscription;
  bool _locationReady = false;
  String _currentStatus = 'accepted';
  bool _ratingShown = false;

  @override
  void initState() {
    super.initState();
    _currentStatus = widget.tripData['status'] ?? 'accepted';
    _initLocation();
  }

  @override
  void dispose() {
    _locationSubscription?.cancel();
    _tripSubscription?.cancel();
    super.dispose();
  }

  Future<void> _initLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever ||
          permission == LocationPermission.denied) {
        setState(() => _locationReady = true);
        _loadRoute();
        return;
      }
      final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);
      setState(() {
        _driverLocation = LatLng(position.latitude, position.longitude);
        _locationReady = true;
      });
      _loadRoute();
      _locationSubscription = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high, distanceFilter: 10),
      ).listen((Position pos) {
        if (mounted)
          setState(() => _driverLocation = LatLng(pos.latitude, pos.longitude));
      });
    } catch (e) {
      print('Location error: $e');
      setState(() => _locationReady = true);
      _loadRoute();
    }
  }

  Future<void> _loadRoute() async {
    setState(() => _isLoadingRoute = true);
    final pickup = widget.tripData['pickupLocation'];
    final dropoff = widget.tripData['dropoffLocation'];
    double destLat;
    double destLng;
    if (_currentStatus == 'accepted') {
      destLat = (pickup['latitude'] as num).toDouble();
      destLng = (pickup['longitude'] as num).toDouble();
    } else {
      destLat = (dropoff['latitude'] as num).toDouble();
      destLng = (dropoff['longitude'] as num).toDouble();
    }
    final result = await ValhallaService.calculateRoute(
      pickupLat: _driverLocation.latitude,
      pickupLng: _driverLocation.longitude,
      dropoffLat: destLat,
      dropoffLng: destLng,
    );
    if (mounted) {
      if (result['success'] && result['polyline'] != null) {
        final points = ValhallaService.decodePolyline(result['polyline']);
        setState(() {
          _routePoints =
              points.map((p) => LatLng(p['lat']!, p['lng']!)).toList();
          _isLoadingRoute = false;
        });
        try {
          _mapController.move(_driverLocation, 15.0);
        } catch (_) {}
      } else {
        setState(() => _isLoadingRoute = false);
      }
    }
  }

  Future<void> _startTrip() async {
    setState(() => _isUpdating = true);
    try {
      await FirebaseFirestore.instance
          .collection('trips')
          .doc(widget.tripId)
          .update({
        'status': 'in_progress',
        'startedAt': FieldValue.serverTimestamp(),
      });
      setState(() => _currentStatus = 'in_progress');
      await _loadRoute();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Naisakay na ang pasahero! Magmaneho nang ligtas at maayos.'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error: $e'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ));
      }
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  Future<void> _completeTrip() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Complete Trip?',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.darkGray)),
        content: const Text(
            'I-confirm na nakarating ang pasahero sa kanyang destinasyon.',
            style: TextStyle(fontSize: 13, color: AppColors.mediumGray)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('No',
                  style: TextStyle(color: AppColors.mediumGray))),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Yes, Complete',
                  style: TextStyle(
                      color: AppColors.success, fontWeight: FontWeight.w700))),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isUpdating = true);
    try {
      await FirebaseFirestore.instance
          .collection('trips')
          .doc(widget.tripId)
          .update({
        'status': 'driver_completed',
        'driverCompletedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Tapos na ang biyahe, naghihintay na lang ng bayad ang pasahero.'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ));
      }

      // ── Listen for commuter payment completion ────────────────────────
      _tripSubscription = FirebaseFirestore.instance
          .collection('trips')
          .doc(widget.tripId)
          .snapshots()
          .listen((doc) async {
        final data = doc.data();
        if (data?['status'] == 'completed' && mounted && !_ratingShown) {
          _ratingShown = true;
          _tripSubscription?.cancel();

          // Fetch commuter name
          final userId = data?['userId'] as String?;
          String commuterName = 'Pasahero';
          if (userId != null) {
            try {
              final userDoc = await FirebaseFirestore.instance
                  .collection('users')
                  .doc(userId)
                  .get();
              commuterName = (userDoc.data())?['fullName'] ?? 'Pasahero';
            } catch (_) {}
          }

          if (mounted) {
            // Navigate to rating screen — replace current screen
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (_) => DriverRatingScreen(
                  tripId: widget.tripId,
                  userId: userId ?? '',
                  commuterName: commuterName,
                ),
              ),
            );
          }
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error: $e'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ));
      }
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('trips')
          .doc(widget.tripId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }

        final tripData = snapshot.data!.data() as Map<String, dynamic>? ?? {};
        final status = tripData['status'] ?? 'accepted';
        final pickup = tripData['pickupLocation'];
        final dropoff = tripData['dropoffLocation'];
        final totalFare = (tripData['totalFare'] as num?)?.toDouble() ?? 0.0;

        final pickupLatLng = pickup != null
            ? LatLng((pickup['latitude'] as num).toDouble(),
                (pickup['longitude'] as num).toDouble())
            : const LatLng(13.9367, 121.6175);

        final dropoffLatLng = dropoff != null
            ? LatLng((dropoff['latitude'] as num).toDouble(),
                (dropoff['longitude'] as num).toDouble())
            : const LatLng(13.9367, 121.6175);

        final isWaitingPayment = status == 'driver_completed';

        return Scaffold(
          backgroundColor: const Color(0xFFF9F9F9),
          appBar: AppBar(
            backgroundColor: AppColors.white,
            elevation: 0,
            shadowColor: Colors.black.withOpacity(0.06),
            automaticallyImplyLeading: false,
            iconTheme: const IconThemeData(color: AppColors.darkGray),
            title: Text(
              isWaitingPayment
                  ? 'Waiting for Payment...'
                  : status == 'accepted'
                      ? 'Going to Pickup'
                      : 'Trip in Progress',
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.darkGray),
            ),
          ),
          body: Column(
            children: [
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                color: isWaitingPayment
                    ? AppColors.primaryBlue.withOpacity(0.08)
                    : status == 'accepted'
                        ? AppColors.warning.withOpacity(0.1)
                        : AppColors.success.withOpacity(0.1),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isWaitingPayment
                          ? Icons.payment_outlined
                          : status == 'accepted'
                              ? Icons.directions_car_outlined
                              : Icons.local_taxi_outlined,
                      size: 16,
                      color: isWaitingPayment
                          ? AppColors.primaryBlue
                          : status == 'accepted'
                              ? AppColors.warning
                              : AppColors.success,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isWaitingPayment
                          ? 'Commuter is selecting payment method'
                          : status == 'accepted'
                              ? 'Heading to pickup location'
                              : 'Trip in progress — navigating to destination',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isWaitingPayment
                            ? AppColors.primaryBlue
                            : status == 'accepted'
                                ? AppColors.warning
                                : AppColors.success,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: !_locationReady || _isLoadingRoute
                    ? const Center(
                        child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 12),
                          Text('Getting your location...',
                              style: TextStyle(color: AppColors.mediumGray)),
                        ],
                      ))
                    : FlutterMap(
                        mapController: _mapController,
                        options: MapOptions(
                            initialCenter: _driverLocation, initialZoom: 15.0),
                        children: [
                          TileLayer(
                              urlTemplate:
                                  'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.taratrike.app'),
                          if (_routePoints.isNotEmpty)
                            PolylineLayer(polylines: [
                              Polyline(
                                  points: _routePoints,
                                  color: AppColors.primaryBlue,
                                  strokeWidth: 4)
                            ]),
                          MarkerLayer(markers: [
                            Marker(
                              point: _driverLocation,
                              width: 48,
                              height: 48,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: AppColors.primaryBlue,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: AppColors.white, width: 2),
                                  boxShadow: [
                                    BoxShadow(
                                        color: AppColors.primaryBlue
                                            .withOpacity(0.4),
                                        blurRadius: 8,
                                        spreadRadius: 2)
                                  ],
                                ),
                                padding: const EdgeInsets.all(6),
                                child: Image.asset(
                                  'assets/images/tlogo.png',
                                  width: 24,
                                  height: 24,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                            Marker(
                              point: pickupLatLng,
                              width: 60,
                              height: 60,
                              child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 4, vertical: 2),
                                        decoration: BoxDecoration(
                                            color: AppColors.success,
                                            borderRadius:
                                                BorderRadius.circular(4)),
                                        child: const Text('PICKUP',
                                            style: TextStyle(
                                                color: AppColors.white,
                                                fontSize: 8,
                                                fontWeight: FontWeight.bold))),
                                    const Icon(Icons.person_pin_circle,
                                        size: 30, color: AppColors.success),
                                  ]),
                            ),
                            Marker(
                              point: dropoffLatLng,
                              width: 60,
                              height: 60,
                              child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 4, vertical: 2),
                                        decoration: BoxDecoration(
                                            color: AppColors.secondaryRed,
                                            borderRadius:
                                                BorderRadius.circular(4)),
                                        child: const Text('DROP OFF',
                                            style: TextStyle(
                                                color: AppColors.white,
                                                fontSize: 8,
                                                fontWeight: FontWeight.bold))),
                                    const Icon(Icons.location_pin,
                                        size: 30,
                                        color: AppColors.secondaryRed),
                                  ]),
                            ),
                          ]),
                        ],
                      ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                decoration: BoxDecoration(
                    color: AppColors.white,
                    border: Border(
                        top:
                            BorderSide(color: Colors.black.withOpacity(0.07)))),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(children: [
                          const Icon(Icons.trip_origin,
                              color: AppColors.success, size: 14),
                          Container(
                              height: 20,
                              width: 1.5,
                              color: Colors.black.withOpacity(0.12)),
                          const Icon(Icons.location_pin,
                              color: AppColors.secondaryRed, size: 14),
                        ]),
                        const SizedBox(width: 12),
                        Expanded(
                            child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(pickup?['name'] ?? 'Pickup',
                                style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.darkGray),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 14),
                            Text(dropoff?['name'] ?? 'Dropoff',
                                style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.darkGray),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                          ],
                        )),
                        Text('PHP ${totalFare.toStringAsFixed(2)}',
                            style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.secondaryRed)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (isWaitingPayment)
                      Container(
                        height: 52,
                        decoration: BoxDecoration(
                            color: AppColors.primaryBlue.withOpacity(0.07),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: AppColors.primaryBlue.withOpacity(0.2))),
                        alignment: Alignment.center,
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                        AppColors.primaryBlue))),
                            SizedBox(width: 10),
                            Text('Hinihintay ang bayad ng pasahero...',
                                style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primaryBlue)),
                          ],
                        ),
                      )
                    else
                      GestureDetector(
                        onTap: _isUpdating
                            ? null
                            : (status == 'accepted'
                                ? _startTrip
                                : _completeTrip),
                        child: Container(
                          height: 52,
                          decoration: BoxDecoration(
                            color: _isUpdating
                                ? AppColors.mediumGray.withOpacity(0.3)
                                : status == 'accepted'
                                    ? AppColors.primaryBlue
                                    : AppColors.success,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: _isUpdating
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                          AppColors.white)))
                              : Text(
                                  status == 'accepted'
                                      ? 'PICKED UP COMMUTER — START TRIP'
                                      : 'COMPLETE TRIP',
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.white,
                                      letterSpacing: 0.5),
                                ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─── Driver Rating Screen ─────────────────────────────────────────────────

class DriverRatingScreen extends StatefulWidget {
  final String tripId;
  final String userId;
  final String commuterName;

  const DriverRatingScreen({
    Key? key,
    required this.tripId,
    required this.userId,
    required this.commuterName,
  }) : super(key: key);

  @override
  State<DriverRatingScreen> createState() => _DriverRatingScreenState();
}

class _DriverRatingScreenState extends State<DriverRatingScreen> {
  int _selectedRating = 0;
  bool _saving = false;

  Future<void> _submitRating() async {
    if (_selectedRating == 0) return;
    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance
          .collection('trips')
          .doc(widget.tripId)
          .update({
        'driverRatingForCommuter': _selectedRating,
      });

      if (widget.userId.isNotEmpty) {
        final userRef =
            FirebaseFirestore.instance.collection('users').doc(widget.userId);
        await FirebaseFirestore.instance.runTransaction((tx) async {
          final snap = await tx.get(userRef);
          final data = snap.data() ?? {};
          final currentRating = (data['rating'] as num?)?.toDouble() ?? 5.0;
          final totalRatings = (data['totalRatings'] as num?)?.toInt() ?? 0;
          final newTotal = totalRatings + 1;
          final newRating =
              ((currentRating * totalRatings) + _selectedRating) / newTotal;
          tx.update(userRef, {
            'rating': double.parse(newRating.toStringAsFixed(1)),
            'totalRatings': newTotal,
          });
        });
      }

      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error: $e'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                      color: AppColors.accentYellow.withOpacity(0.15),
                      shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: const Icon(Icons.star_rounded,
                      size: 44, color: AppColors.accentYellow),
                ),
              ),
              const SizedBox(height: 24),
              const Text('I-rate ang Pasahero',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.darkGray)),
              const SizedBox(height: 8),
              Text('Kumusta ang biyahe kasama si ${widget.commuterName}?',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 14, color: AppColors.mediumGray)),
              const SizedBox(height: 36),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  final star = i + 1;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedRating = star),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(
                        star <= _selectedRating
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 48,
                        color: star <= _selectedRating
                            ? AppColors.accentYellow
                            : Colors.black.withOpacity(0.15),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  _selectedRating == 0
                      ? 'Pumili ng rating'
                      : _selectedRating == 1
                          ? 'Napaka-pangit 😞'
                          : _selectedRating == 2
                              ? 'Hindi maganda 😕'
                              : _selectedRating == 3
                                  ? 'Okay naman 🙂'
                                  : _selectedRating == 4
                                      ? 'Maganda! 😊'
                                      : 'Napakagaling! 🌟',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: _selectedRating == 0
                          ? AppColors.mediumGray
                          : AppColors.accentYellow),
                ),
              ),
              const SizedBox(height: 40),
              GestureDetector(
                onTap: (_selectedRating == 0 || _saving) ? null : _submitRating,
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                    color: _selectedRating == 0
                        ? AppColors.mediumGray.withOpacity(0.3)
                        : AppColors.secondaryRed,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: _saving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                  AppColors.white)))
                      : Text('I-submit ang Rating',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: _selectedRating == 0
                                  ? AppColors.mediumGray
                                  : AppColors.white,
                              letterSpacing: 0.3)),
                ),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () =>
                    Navigator.of(context).popUntil((route) => route.isFirst),
                child: const Center(
                    child: Text('Skip',
                        style: TextStyle(
                            fontSize: 13,
                            color: AppColors.mediumGray,
                            fontWeight: FontWeight.w500))),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
