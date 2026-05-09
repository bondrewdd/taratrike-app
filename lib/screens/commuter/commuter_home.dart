import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../utils/app_theme.dart';
import '../../services/valhalla_service.dart';
import 'fare_estimation_screen.dart';
import 'trip_history_screen.dart';
import '../auth/logout_splash_screen.dart';
import '../auth/set_pickup_location_screen.dart';
import '../support_screen.dart';

class CommuterHome extends StatefulWidget {
  const CommuterHome({Key? key}) : super(key: key);

  @override
  State<CommuterHome> createState() => _CommuterHomeState();
}

class _CommuterHomeState extends State<CommuterHome> {
  int _selectedIndex = 0;
  Map<String, dynamic>? _userData;
  Map<String, dynamic>? _selectedDestination;
  Map<String, dynamic>? _pinnedDestination;
  bool _isLoading = true;

  // ── Carousel ────────────────────────────────────────────────────────────
  final PageController _carouselController = PageController();
  int _currentCarouselPage = 0;
  Timer? _carouselTimer;

  static const _imageSlides = [
    'assets/images/image_1.png',
    'assets/images/image_2.png',
    'assets/images/carousel_3.png',
    'assets/images/carousel_4.png',
  ];

  final List<Map<String, dynamic>> _destinations = [
    {
      'id': 'sm_lucena',
      'name': 'SM CITY LUCENA',
      'latitude': 13.9414,
      'longitude': 121.6234
    },
    {
      'id': 'agora',
      'name': 'AGORA PALENGKE',
      'latitude': 13.9390,
      'longitude': 121.6150
    },
    {
      'id': 'dupay',
      'name': 'DUPAY',
      'latitude': 13.9280,
      'longitude': 121.6210
    },
    {
      'id': 'calayan',
      'name': 'CALAYAN',
      'latitude': 13.9520,
      'longitude': 121.6300
    },
    {'id': 'mmg', 'name': 'MMG', 'latitude': 13.9350, 'longitude': 121.6080},
    {
      'id': 'bayan',
      'name': 'BAYAN',
      'latitude': 13.9430,
      'longitude': 121.6170
    },
  ];

  final Map<String, dynamic> _otherOption = {
    'id': 'other',
    'name': 'OTHER (Pin on Map)',
    'latitude': null,
    'longitude': null,
  };

  String get _verificationStatus =>
      _userData?['idVerificationStatus'] as String? ?? 'not_required';

  bool get _isDiscountActive =>
      _verificationStatus == 'verified' ||
      _verificationStatus == 'not_required';

  String get _effectiveUserType =>
      _isDiscountActive ? (_userData?['userType'] ?? 'regular') : 'regular';

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _startCarouselTimer();
  }

  void _startCarouselTimer() {
    _carouselTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      final next = (_currentCarouselPage + 1) % _imageSlides.length;
      _carouselController.animateToPage(
        next,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _carouselTimer?.cancel();
    _carouselController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (userDoc.exists) {
        final data = userDoc.data()!;
        final pickup = data['fixedPickupLocation'];
        if (pickup != null &&
            pickup['name'] != null &&
            (pickup['name'] as String).startsWith('Custom Location')) {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .update({'fixedPickupLocation.name': 'Home Address'});
          data['fixedPickupLocation']['name'] = 'Home Address';
        }
        setState(() {
          _userData = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading user data: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LogoutSplashScreen()),
        (route) => false,
      );
    }
  }

  Future<void> _openMapPicker() async {
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const _MapPickerSheet(),
    );
    if (result != null) {
      setState(() {
        _pinnedDestination = {
          'id': 'other',
          'name': result['name'],
          'latitude': result['latitude'],
          'longitude': result['longitude']
        };
        _selectedDestination = _pinnedDestination;
      });
    }
  }

  Future<void> _requestRide() async {
    if (_selectedDestination == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Please select a destination'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating));
      return;
    }
    if (_userData == null || _userData!['fixedPickupLocation'] == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Pickup location not set'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating));
      return;
    }
    showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
            child: CircularProgressIndicator(
                valueColor:
                    AlwaysStoppedAnimation<Color>(AppColors.secondaryRed))));
    try {
      final pickup = _userData!['fixedPickupLocation'];
      final result = await ValhallaService.calculateRouteAndFare(
        pickupLat: pickup['latitude'],
        pickupLng: pickup['longitude'],
        dropoffLat: _selectedDestination!['latitude'],
        dropoffLng: _selectedDestination!['longitude'],
        userType: _effectiveUserType,
      );
      if (mounted) Navigator.pop(context);
      if (!result['success']) {
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(result['error'] ?? 'Failed to calculate route'),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating));
        return;
      }
      if (mounted) {
        Navigator.push(
            context,
            MaterialPageRoute(
                builder: (context) => FareEstimationScreen(
                    pickup: pickup,
                    dropoff: _selectedDestination!,
                    routeData: result,
                    userData: _userData!)));
      }
    } catch (e) {
      if (mounted) Navigator.pop(context);
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating));
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      _buildHomeTab(),
      const TripHistoryScreen(),
      _buildProfileTab()
    ];
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: _buildAppBar(),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : pages[_selectedIndex],
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppColors.white,
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: Colors.black.withOpacity(0.06),
      title: Row(
        children: [
          Text('TaraTrike',
              style: AppTheme.brandingFont(
                  fontSize: 22, color: AppColors.primaryBlue)),
          const Spacer(),
          if (_userData != null) ...[
            Text(_userData!['fullName'] ?? '',
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.darkGray)),
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.primaryBlue.withOpacity(0.1),
              child: Text(
                  ((_userData!['fullName'] ?? 'U') as String)[0].toUpperCase(),
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryBlue)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
          color: AppColors.white,
          border:
              Border(top: BorderSide(color: Colors.black.withOpacity(0.07)))),
      child: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        backgroundColor: Colors.transparent,
        elevation: 0,
        selectedItemColor: AppColors.primaryBlue,
        unselectedItemColor: AppColors.mediumGray,
        selectedLabelStyle:
            const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(fontSize: 11),
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Home'),
          BottomNavigationBarItem(
              icon: Icon(Icons.route_outlined),
              activeIcon: Icon(Icons.route_rounded),
              label: 'Mga Biyahe'),
          BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person_rounded),
              label: 'Profile'),
        ],
      ),
    );
  }

  // ── Carousel ──────────────────────────────────────────────────────────────
  Widget _buildCarousel() {
    return Column(
      children: [
        const SizedBox(height: 16),
        SizedBox(
          height: 148,
          child: PageView.builder(
            controller: _carouselController,
            itemCount: _imageSlides.length,
            onPageChanged: (index) =>
                setState(() => _currentCarouselPage = index),
            itemBuilder: (context, index) {
              return Padding(
                padding: EdgeInsets.only(
                  left: index == 0 ? 20 : 8,
                  right: index == _imageSlides.length - 1 ? 20 : 8,
                ),
                child: SizedBox.expand(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.asset(
                      _imageSlides[index],
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: AppColors.primaryBlue.withOpacity(0.1),
                        child: const Center(
                          child: Icon(Icons.image_outlined,
                              size: 40, color: AppColors.mediumGray),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_imageSlides.length, (index) {
            final isActive = index == _currentCarouselPage;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: isActive ? 20 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: isActive
                    ? AppColors.primaryBlue
                    : AppColors.mediumGray.withOpacity(0.35),
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildHomeTab() {
    final bool isOtherSelected = _selectedDestination?['id'] == 'other';
    final Map<String, dynamic>? dropdownValue =
        isOtherSelected ? null : _selectedDestination;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Carousel at top ──────────────────────────────────────────
          _buildCarousel(),
          // ── Rest of content ──────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_userData != null) _buildVerificationBanner(),
                _buildSectionCard(
                    child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionLabel('HOME ADDRESS', Icons.home_outlined),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                          color: const Color(0xFFF3F3F3),
                          borderRadius: BorderRadius.circular(10)),
                      child: Row(
                        children: [
                          const Icon(Icons.location_on,
                              size: 16, color: AppColors.primaryBlue),
                          const SizedBox(width: 10),
                          Expanded(
                              child: Text(
                                  _userData?['fixedPickupLocation']?['name'] ??
                                      'Not set',
                                  style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.darkGray))),
                          GestureDetector(
                            onTap: () async {
                              await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (context) =>
                                          const SetPickupLocationScreen(
                                              isEditing: true)));
                              setState(() => _isLoading = true);
                              _loadUserData();
                            },
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                  color:
                                      AppColors.primaryBlue.withOpacity(0.08),
                                  borderRadius: BorderRadius.circular(6)),
                              child: const Icon(Icons.edit_outlined,
                                  color: AppColors.primaryBlue, size: 15),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text('(Pindutin upang palitan ang home address)',
                        style: TextStyle(
                            fontSize: 11, color: AppColors.mediumGray)),
                  ],
                )),
                const SizedBox(height: 14),
                _buildSectionCard(
                    child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionLabel('PAPUNTA SA?', Icons.place_outlined),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<Map<String, dynamic>>(
                      value: dropdownValue,
                      isExpanded: true,
                      decoration: InputDecoration(
                        hintText: 'Pumili ng destinasyon',
                        hintStyle: const TextStyle(
                            fontSize: 14, color: AppColors.mediumGray),
                        prefixIcon: const Icon(Icons.pin_drop_outlined,
                            size: 18, color: AppColors.mediumGray),
                        filled: true,
                        fillColor: const Color(0xFFF3F3F3),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide.none),
                        enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide.none),
                        focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(
                                color: AppColors.primaryBlue.withOpacity(0.4))),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 14),
                      ),
                      items: [
                        ..._destinations.map((dest) => DropdownMenuItem(
                            value: dest,
                            child: Row(children: [
                              const Icon(Icons.location_on,
                                  size: 15, color: AppColors.secondaryRed),
                              const SizedBox(width: 8),
                              Text(dest['name'],
                                  style: const TextStyle(fontSize: 13))
                            ]))),
                        DropdownMenuItem(
                            value: _otherOption,
                            child: const Row(children: [
                              Icon(Icons.map_outlined,
                                  size: 15, color: AppColors.primaryBlue),
                              SizedBox(width: 8),
                              Text('OTHER (Pin on Map)',
                                  style: TextStyle(fontSize: 13))
                            ])),
                      ],
                      onChanged: (value) async {
                        if (value?['id'] == 'other') {
                          setState(() {
                            _selectedDestination = null;
                            _pinnedDestination = null;
                          });
                          await _openMapPicker();
                        } else {
                          setState(() {
                            _selectedDestination = value;
                            _pinnedDestination = null;
                          });
                        }
                      },
                    ),
                    if (isOtherSelected && _pinnedDestination != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                              color: AppColors.primaryBlue.withOpacity(0.06),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color:
                                      AppColors.primaryBlue.withOpacity(0.25))),
                          child: Row(
                            children: [
                              const Icon(Icons.location_pin,
                                  color: AppColors.primaryBlue, size: 16),
                              const SizedBox(width: 8),
                              Expanded(
                                  child: Text(_pinnedDestination!['name'],
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.primaryBlue,
                                          fontWeight: FontWeight.w500))),
                              GestureDetector(
                                  onTap: _openMapPicker,
                                  child: const Icon(Icons.edit_outlined,
                                      color: AppColors.primaryBlue, size: 15)),
                            ],
                          ),
                        ),
                      ),
                  ],
                )),
                const SizedBox(height: 20),
                GestureDetector(
                  onTap: _requestRide,
                  child: Container(
                    height: 52,
                    decoration: BoxDecoration(
                        color: AppColors.primaryBlue,
                        borderRadius: BorderRadius.circular(12)),
                    alignment: Alignment.center,
                    child: const Text('Tara Trike na!',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.white,
                            letterSpacing: 0.3)),
                  ),
                ),
                const SizedBox(height: 20),
                if (_userData != null) _buildDiscountStatusCard(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({required Widget child}) {
    return Container(
      decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black.withOpacity(0.06))),
      padding: const EdgeInsets.all(18),
      child: child,
    );
  }

  Widget _sectionLabel(String text, IconData icon) {
    return Row(children: [
      Icon(icon, size: 15, color: AppColors.mediumGray),
      const SizedBox(width: 6),
      Text(text,
          style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.mediumGray,
              letterSpacing: 0.6)),
    ]);
  }

  Widget _buildVerificationBanner() {
    if (_verificationStatus == 'not_required' ||
        _verificationStatus == 'verified') return const SizedBox();
    final isPending = _verificationStatus == 'pending';
    final color = isPending ? AppColors.warning : AppColors.error;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
          color: color.withOpacity(0.07),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3))),
      child: Row(children: [
        Icon(isPending ? Icons.hourglass_empty : Icons.cancel_outlined,
            color: color, size: 18),
        const SizedBox(width: 10),
        Expanded(
            child: Text(
          isPending
              ? 'Your ID is pending admin verification. Discount will be applied once approved.'
              : 'Your ID verification was rejected. Contact support or re-register.',
          style: TextStyle(
              fontSize: 12, color: color, fontWeight: FontWeight.w500),
        )),
      ]),
    );
  }

  Widget _buildDiscountStatusCard() {
    final userType = _userData!['userType'] as String? ?? 'regular';
    final isRegular = userType == 'regular';
    Color color;
    String label;
    IconData icon;
    if (isRegular) {
      color = AppColors.mediumGray;
      label = 'REGULAR — Standard Fare';
      icon = Icons.person_outline;
    } else {
      switch (_verificationStatus) {
        case 'verified':
          color = AppColors.success;
          label = '${userType.toUpperCase()} — 20% Discount Active ✅';
          icon = Icons.verified_outlined;
          break;
        case 'pending':
          color = AppColors.warning;
          label = '${userType.toUpperCase()} — Discount Pending Verification ⏳';
          icon = Icons.hourglass_empty;
          break;
        case 'rejected':
          color = AppColors.error;
          label = '${userType.toUpperCase()} — Discount Not Available ❌';
          icon = Icons.cancel_outlined;
          break;
        default:
          color = AppColors.mediumGray;
          label = '${userType.toUpperCase()} — Standard Fare';
          icon = _getUserTypeIcon(userType);
      }
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
          color: color.withOpacity(0.07),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.25))),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 10),
        Text(label,
            style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w600, color: color)),
      ]),
    );
  }

  Widget _buildProfileTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      child: Column(children: [
        Container(
          decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.black.withOpacity(0.06))),
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            CircleAvatar(
              radius: 40,
              backgroundColor: AppColors.primaryBlue.withOpacity(0.1),
              child: Text(
                  ((_userData?['fullName'] ?? 'U') as String)[0].toUpperCase(),
                  style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryBlue)),
            ),
            const SizedBox(height: 14),
            Text(_userData?['fullName'] ?? '',
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.darkGray)),
            const SizedBox(height: 4),
            Text(_userData?['email'] ?? '',
                style:
                    const TextStyle(fontSize: 13, color: AppColors.mediumGray)),
          ]),
        ),
        const SizedBox(height: 14),
        Container(
          decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.black.withOpacity(0.06))),
          child: Column(children: [
            _profileRow('Phone', _userData?['phoneNumber'] ?? '—'),
            _divider(),
            _profileRow('User Type',
                (_userData?['userType'] as String? ?? 'regular').toUpperCase()),
            _divider(),
            _profileRow(
                'Discount',
                _isDiscountActive
                    ? '${((_userData?['discountRate'] ?? 0) * 100).toInt()}%'
                    : 'Pending Verification'),
            _divider(),
            _profileRow('ID Verification',
                _verificationStatus.toUpperCase().replaceAll('_', ' ')),
            _divider(),
            _ratingRow(),
          ]),
        ),
        const SizedBox(height: 24),
        GestureDetector(
          onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => const SupportScreen(userType: 'commuter'))),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.primaryBlue.withOpacity(0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primaryBlue.withOpacity(0.3)),
            ),
            alignment: Alignment.center,
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.support_agent_outlined,
                    size: 16, color: AppColors.primaryBlue),
                SizedBox(width: 8),
                Text('Customer Support',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryBlue)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: _logout,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.error.withOpacity(0.5))),
            alignment: Alignment.center,
            child: const Text('LOG OUT',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.error,
                    letterSpacing: 0.5)),
          ),
        ),
      ]),
    );
  }

  Widget _ratingRow() {
    final rating = (_userData?['rating'] as num?)?.toDouble();
    final totalRatings = (_userData?['totalRatings'] as num?)?.toInt() ?? 0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Row(children: [
        const Text('Rating',
            style: TextStyle(fontSize: 13, color: AppColors.mediumGray)),
        const Spacer(),
        if (rating == null || totalRatings == 0)
          const Text('No ratings yet',
              style: TextStyle(fontSize: 13, color: AppColors.mediumGray))
        else
          Row(children: [
            const Icon(Icons.star_rounded,
                size: 15, color: AppColors.accentYellow),
            const SizedBox(width: 4),
            Text(rating.toStringAsFixed(1),
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.darkGray)),
            const SizedBox(width: 4),
            Text('($totalRatings)',
                style:
                    const TextStyle(fontSize: 12, color: AppColors.mediumGray)),
          ]),
      ]),
    );
  }

  Widget _profileRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Row(children: [
        Text(label,
            style: const TextStyle(fontSize: 13, color: AppColors.mediumGray)),
        const Spacer(),
        Text(value,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.darkGray)),
      ]),
    );
  }

  Widget _divider() =>
      Divider(height: 1, color: Colors.black.withOpacity(0.06));

  IconData _getUserTypeIcon(String userType) {
    switch (userType) {
      case 'student':
        return Icons.school;
      case 'pwd':
        return Icons.accessible;
      case 'senior':
        return Icons.elderly;
      default:
        return Icons.person;
    }
  }
}

// ─── Map Picker Bottom Sheet ───────────────────────────────────────────────

class _MapPickerSheet extends StatefulWidget {
  const _MapPickerSheet();
  @override
  State<_MapPickerSheet> createState() => _MapPickerSheetState();
}

class _MapPickerSheetState extends State<_MapPickerSheet> {
  final MapController _mapController = MapController();
  LatLng _selectedLocation = const LatLng(13.9367, 121.6175);
  bool _locationPinned = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      child: Column(children: [
        Container(
            margin: const EdgeInsets.only(top: 12),
            width: 36,
            height: 4,
            decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.15),
                borderRadius: BorderRadius.circular(2))),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(children: [
            const Icon(Icons.map_outlined,
                color: AppColors.primaryBlue, size: 20),
            const SizedBox(width: 10),
            const Text('Pin Your Destination',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.darkGray)),
            const Spacer(),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                      color: const Color(0xFFF3F3F3),
                      borderRadius: BorderRadius.circular(8)),
                  child: const Icon(Icons.close,
                      size: 18, color: AppColors.mediumGray)),
            ),
          ]),
        ),
        Container(
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
              color: AppColors.primaryBlue.withOpacity(0.06),
              borderRadius: BorderRadius.circular(10)),
          child: const Row(children: [
            Icon(Icons.touch_app_outlined,
                color: AppColors.primaryBlue, size: 16),
            SizedBox(width: 8),
            Text('Tap on the map to pin your destination',
                style: TextStyle(
                    fontSize: 12,
                    color: AppColors.primaryBlue,
                    fontWeight: FontWeight.w500)),
          ]),
        ),
        Expanded(
          child: FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _selectedLocation,
              initialZoom: 14.0,
              onTap: (tapPosition, point) => setState(() {
                _selectedLocation = point;
                _locationPinned = true;
              }),
            ),
            children: [
              TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.taratrike.app'),
              if (_locationPinned)
                MarkerLayer(markers: [
                  Marker(
                      point: _selectedLocation,
                      width: 50,
                      height: 50,
                      child: const Icon(Icons.location_pin,
                          size: 50, color: AppColors.secondaryRed))
                ]),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          decoration: BoxDecoration(
              color: AppColors.white,
              border: Border(
                  top: BorderSide(color: Colors.black.withOpacity(0.07)))),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (_locationPinned)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                    'Pinned: ${_selectedLocation.latitude.toStringAsFixed(5)}, ${_selectedLocation.longitude.toStringAsFixed(5)}',
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.primaryBlue),
                    textAlign: TextAlign.center),
              ),
            GestureDetector(
              onTap: _locationPinned
                  ? () {
                      Navigator.pop(context, {
                        'name':
                            'Pinned (${_selectedLocation.latitude.toStringAsFixed(4)}, ${_selectedLocation.longitude.toStringAsFixed(4)})',
                        'latitude': _selectedLocation.latitude,
                        'longitude': _selectedLocation.longitude,
                      });
                    }
                  : null,
              child: Container(
                height: 52,
                decoration: BoxDecoration(
                    color: _locationPinned
                        ? AppColors.secondaryRed
                        : AppColors.mediumGray.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(12)),
                alignment: Alignment.center,
                child: const Text('CONFIRM DESTINATION',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.white,
                        letterSpacing: 0.5)),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}
