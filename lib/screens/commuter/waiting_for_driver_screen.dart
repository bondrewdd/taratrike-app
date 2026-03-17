import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../utils/app_theme.dart';
import '../../services/valhalla_service.dart';
import '../commuter/commuter_home.dart';
import 'payment_method_screen.dart';

class WaitingForDriverScreen extends StatefulWidget {
  final String tripId;
  final Map<String, dynamic> pickup;
  final Map<String, dynamic> dropoff;
  final double fare;

  const WaitingForDriverScreen({
    Key? key,
    required this.tripId,
    required this.pickup,
    required this.dropoff,
    required this.fare,
  }) : super(key: key);

  @override
  State<WaitingForDriverScreen> createState() => _WaitingForDriverScreenState();
}

class _WaitingForDriverScreenState extends State<WaitingForDriverScreen> {
  final MapController _mapController = MapController();
  List<LatLng> _routePoints = [];
  bool _isLoadingRoute = false;
  String _lastStatus = 'pending';

  Future<void> _loadRoute(Map<String, dynamic> tripData) async {
    final pickup = tripData['pickupLocation'];
    final dropoff = tripData['dropoffLocation'];
    if (pickup == null || dropoff == null) return;
    setState(() => _isLoadingRoute = true);
    final result = await ValhallaService.calculateRoute(
      pickupLat: (pickup['latitude'] as num).toDouble(),
      pickupLng: (pickup['longitude'] as num).toDouble(),
      dropoffLat: (dropoff['latitude'] as num).toDouble(),
      dropoffLng: (dropoff['longitude'] as num).toDouble(),
    );
    if (result['success'] && result['polyline'] != null && mounted) {
      final points = ValhallaService.decodePolyline(result['polyline']);
      setState(() {
        _routePoints = points.map((p) => LatLng(p['lat']!, p['lng']!)).toList();
        _isLoadingRoute = false;
      });
    } else {
      if (mounted) setState(() => _isLoadingRoute = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        shadowColor: Colors.black.withOpacity(0.06),
        automaticallyImplyLeading: false,
        title: const Text('Naghahanap ng Driver...', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.darkGray)),
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('trips').doc(widget.tripId).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          final tripData = snapshot.data!.data() as Map<String, dynamic>? ?? {};
          final status = tripData['status'] ?? 'pending';

          // Load route when driver accepts
          if (status == 'accepted' && _lastStatus != 'accepted') {
            _lastStatus = 'accepted';
            WidgetsBinding.instance.addPostFrameCallback((_) => _loadRoute(tripData));
          }

          // ── Driver completed → show payment screen ──────────────────
          if (status == 'driver_completed' && _lastStatus != 'driver_completed') {
            _lastStatus = 'driver_completed';
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(
                    builder: (_) => PaymentMethodScreen(
                      tripId: widget.tripId,
                      totalFare: widget.fare,
                    ),
                  ),
                );
              }
            });
          }

          // Cancelled
          if (status == 'cancelled') {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const CommuterHome()),
                  (route) => false,
                );
              }
            });
          }

          if (status == 'pending') return _buildWaitingView(context);
          if (status == 'accepted' || status == 'in_progress') return _buildMapView(context, tripData, status);
          if (status == 'driver_completed') return _buildMapView(context, tripData, 'in_progress');

          return _buildWaitingView(context);
        },
      ),
    );
  }

  Widget _buildWaitingView(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(AppColors.secondaryRed)),
            const SizedBox(height: 24),
            const Text('Naghahanap ng Driver...', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.darkGray)),
            const SizedBox(height: 12),
            const Text('Mangyaring maghintay habang hinahanap namin ang driver para sa inyo.', style: TextStyle(fontSize: 13, color: AppColors.mediumGray), textAlign: TextAlign.center),
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.black.withOpacity(0.06)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('TRIP DETAILS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.mediumGray, letterSpacing: 0.7)),
                  const SizedBox(height: 14),
                  _infoRow('From', widget.pickup['name']),
                  const SizedBox(height: 8),
                  _infoRow('To', widget.dropoff['name']),
                  const SizedBox(height: 8),
                  _infoRow('Fare', 'PHP ${widget.fare.toStringAsFixed(2)}'),
                ],
              ),
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: () => _cancelTrip(context),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 13),
                decoration: BoxDecoration(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.error.withOpacity(0.4)),
                ),
                child: const Text('CANCEL REQUEST', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.error, letterSpacing: 0.5)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: AppColors.mediumGray)),
        Flexible(child: Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.darkGray), textAlign: TextAlign.right, overflow: TextOverflow.ellipsis)),
      ],
    );
  }

  Widget _buildMapView(BuildContext context, Map<String, dynamic> tripData, String status) {
    final pickup = tripData['pickupLocation'];
    final dropoff = tripData['dropoffLocation'];
    final driverId = tripData['driverId'];

    final pickupLatLng = pickup != null
        ? LatLng((pickup['latitude'] as num).toDouble(), (pickup['longitude'] as num).toDouble())
        : const LatLng(13.9367, 121.6175);

    final dropoffLatLng = dropoff != null
        ? LatLng((dropoff['latitude'] as num).toDouble(), (dropoff['longitude'] as num).toDouble())
        : const LatLng(13.9367, 121.6175);

    return Column(
      children: [
        // Status banner
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          color: status == 'accepted'
              ? AppColors.success.withOpacity(0.1)
              : AppColors.primaryBlue.withOpacity(0.08),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                status == 'accepted' ? Icons.check_circle_outline : Icons.local_taxi_outlined,
                size: 16,
                color: status == 'accepted' ? AppColors.success : AppColors.primaryBlue,
              ),
              const SizedBox(width: 8),
              Text(
                status == 'accepted' ? 'Papunta na ang trike!' : 'Trip in progress!',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: status == 'accepted' ? AppColors.success : AppColors.primaryBlue),
              ),
            ],
          ),
        ),

        // Map
        Expanded(
          child: _isLoadingRoute
              ? const Center(child: CircularProgressIndicator())
              : FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(initialCenter: pickupLatLng, initialZoom: 14.0),
                  children: [
                    TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'com.taratrike.app'),
                    if (_routePoints.isNotEmpty)
                      PolylineLayer(polylines: [Polyline(points: _routePoints, color: AppColors.primaryBlue, strokeWidth: 4)]),
                    MarkerLayer(markers: [
                      Marker(point: pickupLatLng, width: 50, height: 50, child: const Icon(Icons.trip_origin, size: 40, color: AppColors.success)),
                      Marker(point: dropoffLatLng, width: 50, height: 50, child: const Icon(Icons.location_pin, size: 40, color: AppColors.secondaryRed)),
                    ]),
                  ],
                ),
        ),

        // ── Driver info panel ─────────────────────────────────────────
        if (driverId != null)
          FutureBuilder<DocumentSnapshot>(
            future: FirebaseFirestore.instance.collection('drivers').doc(driverId).get(),
            builder: (context, snapshot) {
              final driverData = snapshot.data?.data() as Map<String, dynamic>?;
              final rating = (driverData?['rating'] as num?)?.toDouble();

              return Container(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  border: Border(top: BorderSide(color: Colors.black.withOpacity(0.07))),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: AppColors.secondaryRed.withOpacity(0.1),
                          child: Text(
                            (driverData?['fullName'] ?? 'D')[0].toUpperCase(),
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.secondaryRed),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                driverData?['fullName'] ?? 'Driver',
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.darkGray),
                              ),
                              const SizedBox(height: 4),
                              Row(children: [
                                // ── Prominent rating badge ──────────────
                                if (rating != null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppColors.accentYellow.withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: AppColors.accentYellow.withOpacity(0.4)),
                                    ),
                                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                                      const Icon(Icons.star_rounded, size: 13, color: AppColors.accentYellow),
                                      const SizedBox(width: 3),
                                      Text(
                                        rating.toStringAsFixed(1),
                                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.darkGray),
                                      ),
                                    ]),
                                  ),
                                if (rating != null) const SizedBox(width: 8),
                                Text(
                                  driverData?['plateNumber'] ?? '',
                                  style: const TextStyle(fontSize: 12, color: AppColors.mediumGray),
                                ),
                              ]),
                            ],
                          ),
                        ),
                        Text(
                          'PHP ${widget.fare.toStringAsFixed(2)}',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.secondaryRed),
                        ),
                      ],
                    ),
                    if (status == 'in_progress') ...[
                      const SizedBox(height: 12),
                      GestureDetector(
                        onTap: () {},
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          decoration: BoxDecoration(
                            color: AppColors.error.withOpacity(0.06),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.error.withOpacity(0.4)),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.emergency_outlined, color: AppColors.error, size: 16),
                              SizedBox(width: 6),
                              Text('SOS / HELP', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.error, letterSpacing: 0.5)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
      ],
    );
  }

  Future<void> _cancelTrip(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Kanselahin ang biyahe?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.darkGray)),
        content: const Text('Sigurado ka na gusto mong kanselahin ang biyahe?', style: TextStyle(fontSize: 13, color: AppColors.mediumGray)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('No', style: TextStyle(color: AppColors.mediumGray))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Yes, Cancel', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w700))),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      try {
        await FirebaseFirestore.instance.collection('trips').doc(widget.tripId).update({
          'status': 'cancelled',
          'updatedAt': FieldValue.serverTimestamp(),
        });
        if (context.mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const CommuterHome()),
            (route) => false,
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Error cancelling trip: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ));
        }
      }
    }
  }
}