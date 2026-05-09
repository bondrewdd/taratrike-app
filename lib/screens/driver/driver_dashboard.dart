import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../utils/app_theme.dart';
import 'driver_trip_history_screen.dart';
import 'driver_earnings_screen.dart';
import '../auth/logout_splash_screen.dart';
import 'driver_active_trip_screen.dart';
import '../support_screen.dart';

class DriverDashboard extends StatefulWidget {
  const DriverDashboard({Key? key}) : super(key: key);

  @override
  State<DriverDashboard> createState() => _DriverDashboardState();
}

class _DriverDashboardState extends State<DriverDashboard> {
  Map<String, dynamic>? _driverData;
  bool _isAvailable = false;
  bool _isLoading = true;

  // ── Audio ──────────────────────────────────────────────────────────────
  final AudioPlayer _audioPlayer = AudioPlayer();
  final Set<String> _knownTripIds = {};
  bool _isFirstLoad = true;

  // ── Carousel ────────────────────────────────────────────────────────────
  final PageController _carouselController = PageController();
  int _currentCarouselPage = 0;
  Timer? _carouselTimer;

  // Image slides (index 1 onward; index 0 is bulletin)
  static const _imageSlides = [
    'assets/images/carousel_1.png',
    'assets/images/image_1.png',
    'assets/images/image_2.png',
    'assets/images/carousel_4.png',
  ];

  // total = 1 bulletin + image slides
  int get _totalSlides => 1 + _imageSlides.length;

  @override
  void initState() {
    super.initState();
    _loadDriverData();
    _startCarouselTimer();
  }

  void _startCarouselTimer() {
    _carouselTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      final next = (_currentCarouselPage + 1) % _totalSlides;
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
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _playHorn() async {
    try {
      await _audioPlayer.stop();
      await _audioPlayer.play(AssetSource('sounds/horn.mp3'));
    } catch (e) {
      debugPrint('Audio error: $e');
    }
  }

  Future<void> _loadDriverData() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;
      final driverDoc = await FirebaseFirestore.instance
          .collection('drivers')
          .doc(user.uid)
          .get();
      if (driverDoc.exists) {
        setState(() {
          _driverData = driverDoc.data();
          _isAvailable = _driverData?['isAvailable'] ?? false;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading driver data: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleAvailability() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;
      final newStatus = !_isAvailable;
      await FirebaseFirestore.instance
          .collection('drivers')
          .doc(user.uid)
          .update({
        'isAvailable': newStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      setState(() => _isAvailable = newStatus);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content:
              Text(newStatus ? 'You are now available' : 'You are now offline'),
          backgroundColor: newStatus ? AppColors.success : AppColors.mediumGray,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error updating status: $e'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ));
      }
    }
  }

  Future<void> _logout() async {
    Navigator.pop(context);
    await FirebaseAuth.instance.signOut();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LogoutSplashScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFFF9F9F9),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: _buildAppBar(),
      drawer: _buildDrawer(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(0, 0, 0, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildCarousel(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildSummaryCard(),
                  const SizedBox(height: 16),
                  _buildAvailabilityToggle(),
                  const SizedBox(height: 24),
                  _buildIncomingRequests(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Carousel ─────────────────────────────────────────────────────────────
  Widget _buildCarousel() {
    return Column(
      children: [
        const SizedBox(height: 16),
        SizedBox(
          height: 148,
          child: PageView.builder(
            controller: _carouselController,
            itemCount: _totalSlides,
            onPageChanged: (index) =>
                setState(() => _currentCarouselPage = index),
            itemBuilder: (context, index) {
              return Padding(
                padding: EdgeInsets.only(
                  left: index == 0 ? 20 : 8,
                  right: index == _totalSlides - 1 ? 20 : 8,
                ),
                child: index == 0
                    ? _buildBulletinCard()
                    : _buildImageCard(_imageSlides[index - 1]),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_totalSlides, (index) {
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
      ],
    );
  }

  // ── Bulletin card (index 0) — reads from Firestore ───────────────────────
  Widget _buildBulletinCard() {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('announcements')
          .doc('bulletin')
          .snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data() as Map<String, dynamic>?;
        final title = data?['title'] as String? ?? 'Announcements';
        final body =
            data?['body'] as String? ?? 'Wala pang abiso mula sa admin.';
        final updatedAt = data?['updatedAt'] as Timestamp?;

        return Container(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.primaryBlue.withOpacity(0.2)),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryBlue.withOpacity(0.06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(children: [
                    const Icon(Icons.campaign_rounded,
                        size: 12, color: AppColors.primaryBlue),
                    const SizedBox(width: 5),
                    const Text('BULLETIN',
                        style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryBlue,
                            letterSpacing: 0.8)),
                  ]),
                ),
                const Spacer(),
                if (updatedAt != null)
                  Text(
                    _formatDate(updatedAt.toDate()),
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.mediumGray),
                  ),
              ]),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.darkGray),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                body,
                style: const TextStyle(
                    fontSize: 12, color: AppColors.mediumGray, height: 1.4),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return '${months[date.month - 1]} ${date.day}';
  }

  // ── Image card ────────────────────────────────────────────────────────────
  Widget _buildImageCard(String imagePath) {
    return SizedBox.expand(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Image.asset(
          imagePath,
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
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppColors.white,
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: Colors.black.withOpacity(0.06),
      iconTheme: const IconThemeData(color: AppColors.darkGray),
      title: Row(
        children: [
          Text('TaraTrike',
              style: AppTheme.brandingFont(
                  fontSize: 22, color: AppColors.primaryBlue)),
          const Spacer(),
          Text(_driverData?['fullName'] ?? 'Driver',
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.darkGray)),
        ],
      ),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: AppColors.white,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: AppColors.secondaryRed.withOpacity(0.1),
                    child: Text(
                      (_driverData?['fullName'] ?? 'D')[0].toUpperCase(),
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.secondaryRed),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _driverData?['fullName'] ?? 'Driver',
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.darkGray),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Row(children: [
                          const Icon(Icons.star_rounded,
                              size: 14, color: AppColors.accentYellow),
                          const SizedBox(width: 3),
                          Text('${_driverData?['rating'] ?? 5.0}',
                              style: const TextStyle(
                                  fontSize: 13, color: AppColors.mediumGray)),
                        ]),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            const SizedBox(height: 8),
            _drawerTile(
                icon: Icons.grid_view_rounded,
                label: 'Dashboard',
                onTap: () => Navigator.pop(context)),
            _drawerTile(
              icon: Icons.route_outlined,
              label: 'Mga Biyahe',
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const DriverTripHistoryScreen()));
              },
            ),
            _drawerTile(
              icon: Icons.account_balance_wallet_outlined,
              label: 'Kita',
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const DriverEarningsScreen()));
              },
            ),
            _drawerTile(
              icon: Icons.support_agent_outlined,
              label: 'Customer Support',
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) =>
                            const SupportScreen(userType: 'driver')));
              },
            ),
            const Spacer(),
            const Divider(height: 1),
            _drawerTile(
                icon: Icons.logout_rounded,
                label: 'Logout',
                onTap: _logout,
                color: AppColors.error),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _drawerTile(
      {required IconData icon,
      required String label,
      required VoidCallback onTap,
      Color? color}) {
    final fg = color ?? AppColors.darkGray;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        child: Row(children: [
          Icon(icon, size: 20, color: fg),
          const SizedBox(width: 14),
          Text(label,
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w500, color: fg)),
        ]),
      ),
    );
  }

  Widget _buildSummaryCard() {
    final user = FirebaseAuth.instance.currentUser;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Today's Summary",
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.mediumGray,
                  letterSpacing: 0.4)),
          const SizedBox(height: 16),
          StreamBuilder<QuerySnapshot>(
            stream: user == null
                ? const Stream.empty()
                : FirebaseFirestore.instance
                    .collection('trips')
                    .where('driverId', isEqualTo: user.uid)
                    .where('status', isEqualTo: 'completed')
                    .snapshots(),
            builder: (context, snapshot) {
              double totalEarnings = 0;
              int todayCount = 0;
              if (snapshot.hasData) {
                final now = DateTime.now();
                final startOfDay = DateTime(now.year, now.month, now.day);
                for (var doc in snapshot.data!.docs) {
                  final trip = doc.data() as Map<String, dynamic>;
                  final createdAt = trip['createdAt'];
                  if (createdAt != null) {
                    final date = (createdAt as Timestamp).toDate();
                    if (date.isAfter(startOfDay)) {
                      todayCount++;
                      totalEarnings +=
                          (trip['totalFare'] as num?)?.toDouble() ?? 0.0;
                    }
                  }
                }
              }
              return Row(children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Kita',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.mediumGray)),
                      const SizedBox(height: 4),
                      Text('PHP ${totalEarnings.toStringAsFixed(2)}',
                          style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: AppColors.darkGray)),
                    ],
                  ),
                ),
                Container(
                    width: 1,
                    height: 40,
                    color: Colors.black.withOpacity(0.08)),
                const SizedBox(width: 20),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Biyahe',
                        style: TextStyle(
                            fontSize: 12, color: AppColors.mediumGray)),
                    const SizedBox(height: 4),
                    Text('$todayCount',
                        style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: AppColors.darkGray)),
                  ],
                ),
              ]);
            },
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 14),
          Row(children: [
            const Icon(Icons.star_rounded,
                size: 16, color: AppColors.accentYellow),
            const SizedBox(width: 6),
            Text('Rating: ${_driverData?['rating'] ?? 5.0}',
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.darkGray)),
            const Spacer(),
            Text('${_driverData?['totalTrips'] ?? 0} na biyahe',
                style:
                    const TextStyle(fontSize: 13, color: AppColors.mediumGray)),
          ]),
        ],
      ),
    );
  }

  Widget _buildAvailabilityToggle() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
              color: _isAvailable ? AppColors.success : AppColors.mediumGray,
              shape: BoxShape.circle),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Status',
                style: TextStyle(fontSize: 12, color: AppColors.mediumGray)),
            const SizedBox(height: 2),
            Text(
              _isAvailable ? 'AVAILABLE' : 'OFFLINE',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color:
                      _isAvailable ? AppColors.success : AppColors.mediumGray,
                  letterSpacing: 0.5),
            ),
          ],
        ),
        const Spacer(),
        Switch(
          value: _isAvailable,
          onChanged: (value) => _toggleAvailability(),
          activeColor: AppColors.success,
          activeTrackColor: AppColors.success.withOpacity(0.2),
          inactiveThumbColor: AppColors.mediumGray,
          inactiveTrackColor: AppColors.mediumGray.withOpacity(0.15),
        ),
      ]),
    );
  }

  Widget _buildIncomingRequests() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Mga Pasahero',
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.darkGray)),
        const SizedBox(height: 12),
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('trips')
              .where('status', isEqualTo: 'pending')
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.black.withOpacity(0.06))),
                child: Center(
                    child: Text('Error loading requests\n${snapshot.error}',
                        style: const TextStyle(color: AppColors.error),
                        textAlign: TextAlign.center)),
              );
            }

            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              _knownTripIds.clear();
              _isFirstLoad = true;
              return Container(
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.black.withOpacity(0.06))),
                child: const Center(
                  child: Column(children: [
                    Icon(Icons.inbox_outlined,
                        size: 36, color: AppColors.mediumGray),
                    SizedBox(height: 10),
                    Text('wala pang pasahero',
                        style: TextStyle(
                            fontSize: 14, color: AppColors.mediumGray)),
                  ]),
                ),
              );
            }

            final docs = snapshot.data!.docs.toList();
            docs.sort((a, b) {
              final aTime = (a.data() as Map<String, dynamic>)['createdAt'];
              final bTime = (b.data() as Map<String, dynamic>)['createdAt'];
              if (aTime == null || bTime == null) return 0;
              return (bTime as Timestamp).compareTo(aTime as Timestamp);
            });

            if (_isFirstLoad) {
              for (final doc in docs) {
                _knownTripIds.add(doc.id);
              }
              _isFirstLoad = false;
            } else {
              bool hasNew = false;
              for (final doc in docs) {
                if (!_knownTripIds.contains(doc.id)) {
                  _knownTripIds.add(doc.id);
                  hasNew = true;
                }
              }
              if (hasNew) {
                WidgetsBinding.instance
                    .addPostFrameCallback((_) => _playHorn());
              }
            }

            return Column(
              children: docs
                  .take(5)
                  .map((doc) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _buildRequestCard(
                            doc.id, doc.data() as Map<String, dynamic>),
                      ))
                  .toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildRequestCard(String tripId, Map<String, dynamic> trip) {
    final userId = trip['userId'] as String?;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                  color: AppColors.secondaryRed.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(20)),
              child: const Row(children: [
                Icon(Icons.circle, size: 7, color: AppColors.secondaryRed),
                SizedBox(width: 6),
                Text('NEW REQUEST',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.secondaryRed,
                        letterSpacing: 0.5)),
              ]),
            ),
            const Spacer(),
            Text(
                'PHP ${(trip['totalFare'] as num?)?.toStringAsFixed(2) ?? '0.00'}',
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.darkGray)),
          ]),
          const SizedBox(height: 14),
          if (userId != null)
            FutureBuilder<DocumentSnapshot>(
              future: FirebaseFirestore.instance
                  .collection('users')
                  .doc(userId)
                  .get(),
              builder: (context, snap) {
                final user = snap.data?.data() as Map<String, dynamic>?;
                final rating = (user?['rating'] as num?)?.toDouble();
                final totalRatings =
                    (user?['totalRatings'] as num?)?.toInt() ?? 0;
                final name = user?['fullName'] ?? 'Pasahero';

                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue.withOpacity(0.04),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: AppColors.primaryBlue.withOpacity(0.15)),
                  ),
                  child: Row(children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.primaryBlue.withOpacity(0.1),
                      child: Text(
                        name[0].toUpperCase(),
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryBlue),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name,
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.darkGray)),
                          Text(
                            user?['userType']?.toString().toUpperCase() ??
                                'REGULAR',
                            style: const TextStyle(
                                fontSize: 11, color: AppColors.mediumGray),
                          ),
                        ],
                      ),
                    ),
                    if (rating != null && totalRatings > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.accentYellow.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: AppColors.accentYellow.withOpacity(0.4)),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.star_rounded,
                              size: 13, color: AppColors.accentYellow),
                          const SizedBox(width: 3),
                          Text(
                            rating.toStringAsFixed(1),
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.darkGray),
                          ),
                        ]),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F3F3),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text('New',
                            style: TextStyle(
                                fontSize: 11,
                                color: AppColors.mediumGray,
                                fontWeight: FontWeight.w500)),
                      ),
                  ]),
                );
              },
            ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(children: [
                const Icon(Icons.trip_origin,
                    size: 14, color: AppColors.success),
                Container(
                    width: 1.5,
                    height: 24,
                    color: Colors.black.withOpacity(0.12)),
                const Icon(Icons.location_on,
                    size: 14, color: AppColors.secondaryRed),
              ]),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(trip['pickupLocation']?['name'] ?? 'Unknown',
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.darkGray),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 16),
                    Text(trip['dropoffLocation']?['name'] ?? 'Unknown',
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.darkGray),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
                color: const Color(0xFFF3F3F3),
                borderRadius: BorderRadius.circular(8)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.straighten_outlined,
                    size: 13, color: AppColors.mediumGray),
                const SizedBox(width: 5),
                Text(
                    '${(trip['distance'] as num?)?.toStringAsFixed(2) ?? '0'} km',
                    style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.mediumGray,
                        fontWeight: FontWeight.w500)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: GestureDetector(
                onTap: () => _acceptTrip(tripId),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  decoration: BoxDecoration(
                      color: AppColors.secondaryRed,
                      borderRadius: BorderRadius.circular(10)),
                  alignment: Alignment.center,
                  child: const Text('ACCEPT',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.white,
                          letterSpacing: 0.5)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GestureDetector(
                onTap: () => _declineTrip(tripId),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  decoration: BoxDecoration(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      border:
                          Border.all(color: Colors.black.withOpacity(0.15))),
                  alignment: Alignment.center,
                  child: const Text('DECLINE',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.mediumGray,
                          letterSpacing: 0.5)),
                ),
              ),
            ),
          ]),
        ],
      ),
    );
  }

  Future<void> _acceptTrip(String tripId) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;
      await FirebaseFirestore.instance.collection('trips').doc(tripId).update({
        'driverId': user.uid,
        'status': 'accepted',
        'acceptedAt': FieldValue.serverTimestamp(),
      });
      final tripDoc = await FirebaseFirestore.instance
          .collection('trips')
          .doc(tripId)
          .get();
      if (mounted && tripDoc.exists) {
        Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => DriverActiveTripScreen(
                    tripId: tripId, tripData: tripDoc.data()!)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Error accepting trip: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating));
      }
    }
  }

  Future<void> _declineTrip(String tripId) async {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Trip declined'), behavior: SnackBarBehavior.floating));
    }
  }
}
