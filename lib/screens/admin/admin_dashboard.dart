import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../auth/logout_splash_screen.dart';
import '../../utils/app_theme.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({Key? key}) : super(key: key);

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _selectedIndex = 0;

  final List<_NavItem> _navItems = const [
    _NavItem(icon: Icons.grid_view_rounded, label: 'Overview'),
    _NavItem(icon: Icons.shield_outlined, label: 'Verifications'),
    _NavItem(icon: Icons.people_outline, label: 'Users'),
    _NavItem(
        icon: Icons.two_wheeler, label: 'Drivers'), // ← tricycle/driver icon
    _NavItem(icon: Icons.route_outlined, label: 'Trips'),
    _NavItem(icon: Icons.tune_rounded, label: 'Settings'),
    _NavItem(icon: Icons.headset_mic_outlined, label: 'Support'),
  ];

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width > 600;

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      body: Row(
        children: [
          // ── Sidebar ──────────────────────────────────────────────────
          Container(
            width: isWide ? 200 : 64,
            decoration: BoxDecoration(
              color: AppColors.white,
              border: Border(
                  right: BorderSide(color: Colors.black.withOpacity(0.07))),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(
                      horizontal: isWide ? 20 : 12, vertical: 24),
                  child: isWide
                      ? Text('TaraTrike',
                          style: AppTheme.brandingFont(
                              fontSize: 20, color: AppColors.secondaryRed))
                      : const SizedBox.shrink(),
                ),
                Divider(height: 1, color: Colors.black.withOpacity(0.07)),
                const SizedBox(height: 8),
                ...List.generate(_navItems.length, (i) {
                  final item = _navItems[i];
                  final selected = _selectedIndex == i;
                  Widget tile = _buildNavTile(
                    icon: item.icon,
                    label: item.label,
                    selected: selected,
                    isWide: isWide,
                    onTap: () => setState(() => _selectedIndex = i),
                  );
                  // Verifications badge
                  if (i == 1) {
                    return Stack(children: [
                      tile,
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('users')
                            .where('idVerificationStatus', isEqualTo: 'pending')
                            .snapshots(),
                        builder: (context, snapshot) {
                          final count = snapshot.data?.docs.length ?? 0;
                          if (count == 0) return const SizedBox();
                          return Positioned(
                            right: isWide ? 16 : 8,
                            top: 10,
                            child: Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                    color: AppColors.error,
                                    shape: BoxShape.circle)),
                          );
                        },
                      ),
                    ]);
                  }
                  // Support badge
                  if (i == 6) {
                    return Stack(children: [
                      tile,
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('support_tickets')
                            .where('status', isEqualTo: 'open')
                            .snapshots(),
                        builder: (context, snapshot) {
                          final count = snapshot.data?.docs.length ?? 0;
                          if (count == 0) return const SizedBox();
                          return Positioned(
                            right: isWide ? 16 : 8,
                            top: 10,
                            child: Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                    color: AppColors.error,
                                    shape: BoxShape.circle)),
                          );
                        },
                      ),
                    ]);
                  }
                  return tile;
                }),
                const Spacer(),
                Divider(height: 1, color: Colors.black.withOpacity(0.07)),
                _buildNavTile(
                  icon: Icons.logout_rounded,
                  label: 'Logout',
                  selected: false,
                  isWide: isWide,
                  onTap: () async {
                    await FirebaseAuth.instance.signOut();
                    if (context.mounted) {
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(
                            builder: (_) => const LogoutSplashScreen()),
                        (route) => false,
                      );
                    }
                  },
                  color: AppColors.mediumGray,
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),

          // ── Main content ──────────────────────────────────────────────
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  color: AppColors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
                  child: Row(children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('TaraTrike Admin',
                            style: AppTheme.brandingFont(
                                fontSize: 20, color: AppColors.secondaryRed)),
                        Text(_navItems[_selectedIndex].label,
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.mediumGray)),
                      ],
                    ),
                  ]),
                ),
                Divider(height: 1, color: Colors.black.withOpacity(0.07)),
                Expanded(child: _buildContent()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavTile(
      {required IconData icon,
      required String label,
      required bool selected,
      required bool isWide,
      required VoidCallback onTap,
      Color? color}) {
    final fg =
        color ?? (selected ? AppColors.secondaryRed : AppColors.mediumGray);
    final bg = selected
        ? AppColors.secondaryRed.withOpacity(0.06)
        : Colors.transparent;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        padding:
            EdgeInsets.symmetric(horizontal: isWide ? 12 : 8, vertical: 10),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
        child: Row(children: [
          Icon(icon, size: 20, color: fg),
          if (isWide) ...[
            const SizedBox(width: 10),
            Text(label,
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: fg)),
          ],
        ]),
      ),
    );
  }

  Widget _buildContent() {
    switch (_selectedIndex) {
      case 0:
        return _buildOverviewView();
      case 1:
        return _buildVerificationsView();
      case 2:
        return _buildUsersView();
      case 3:
        return _buildDriversView();
      case 4:
        return _buildTripsView();
      case 5:
        return _buildSettingsView();
      case 6:
        return _buildSupportView();
      default:
        return _buildOverviewView();
    }
  }

  // ── Overview ──────────────────────────────────────────────────────────────

  Widget _buildOverviewView() {
    final isWide = MediaQuery.of(context).size.width > 600;
    final statCards = [
      _StatCardData(
          label: 'Total Users',
          stream: FirebaseFirestore.instance.collection('users').snapshots(),
          valueBuilder: (s) => '${s.data?.docs.length ?? 0}',
          accent: AppColors.primaryBlue),
      _StatCardData(
          label: 'Drivers',
          stream: FirebaseFirestore.instance.collection('drivers').snapshots(),
          valueBuilder: (s) => '${s.data?.docs.length ?? 0}',
          accent: AppColors.secondaryRed),
      _StatCardData(
          label: 'Active Trips',
          stream: FirebaseFirestore.instance.collection('trips').where('status',
              whereIn: ['pending', 'accepted', 'in_progress']).snapshots(),
          valueBuilder: (s) => '${s.data?.docs.length ?? 0}',
          accent: AppColors.warning),
      _StatCardData(
        label: 'Revenue',
        stream: FirebaseFirestore.instance
            .collection('trips')
            .where('status', isEqualTo: 'completed')
            .snapshots(),
        valueBuilder: (s) {
          double total = 0;
          for (var d in s.data?.docs ?? []) {
            total += ((d.data() as Map<String, dynamic>)['totalFare'] ?? 0.0);
          }
          return 'PHP ${total.toStringAsFixed(0)}';
        },
        accent: AppColors.success,
      ),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isWide)
            Row(
                children: statCards
                    .map((d) => Expanded(
                        child: Padding(
                            padding: EdgeInsets.only(
                                right: d == statCards.last ? 0 : 16),
                            child: _StatCard(
                                label: d.label,
                                stream: d.stream,
                                valueBuilder: d.valueBuilder,
                                accent: d.accent))))
                    .toList())
          else
            Column(children: [
              Row(children: [
                Expanded(
                    child: _StatCard(
                        label: statCards[0].label,
                        stream: statCards[0].stream,
                        valueBuilder: statCards[0].valueBuilder,
                        accent: statCards[0].accent)),
                const SizedBox(width: 12),
                Expanded(
                    child: _StatCard(
                        label: statCards[1].label,
                        stream: statCards[1].stream,
                        valueBuilder: statCards[1].valueBuilder,
                        accent: statCards[1].accent)),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                    child: _StatCard(
                        label: statCards[2].label,
                        stream: statCards[2].stream,
                        valueBuilder: statCards[2].valueBuilder,
                        accent: statCards[2].accent)),
                const SizedBox(width: 12),
                Expanded(
                    child: _StatCard(
                        label: statCards[3].label,
                        stream: statCards[3].stream,
                        valueBuilder: statCards[3].valueBuilder,
                        accent: statCards[3].accent)),
              ]),
            ]),
          const SizedBox(height: 20),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .where('idVerificationStatus', isEqualTo: 'pending')
                .snapshots(),
            builder: (context, snapshot) {
              final count = snapshot.data?.docs.length ?? 0;
              if (count == 0) return const SizedBox();
              return Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: _AlertBanner(
                    message:
                        '$count ID verification${count > 1 ? 's' : ''} pending review',
                    onTap: () => setState(() => _selectedIndex = 1)),
              );
            },
          ),
          const Text('Recent Trips',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.darkGray)),
          const SizedBox(height: 12),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('trips')
                .orderBy('createdAt', descending: true)
                .limit(8)
                .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData)
                return const Center(child: CircularProgressIndicator());
              return _MinimalTable(
                headers: const ['Route', 'Fare', 'Status'],
                rows: snapshot.data!.docs.map((doc) {
                  final t = doc.data() as Map<String, dynamic>;
                  return <String>[
                    '${t['pickupLocation']?['name'] ?? '—'} → ${t['dropoffLocation']?['name'] ?? '—'}',
                    'PHP ${(t['totalFare'] as num?)?.toStringAsFixed(2) ?? '0.00'}',
                    (t['status'] ?? 'unknown') as String,
                  ];
                }).toList(),
                statusCol: 2,
              );
            },
          ),
        ],
      ),
    );
  }

  // ── Verifications ─────────────────────────────────────────────────────────

  Widget _buildVerificationsView() {
    return DefaultTabController(
      length: 3,
      child: Column(children: [
        Container(
          color: AppColors.white,
          child: const TabBar(
            labelColor: AppColors.secondaryRed,
            unselectedLabelColor: AppColors.mediumGray,
            indicatorColor: AppColors.secondaryRed,
            indicatorWeight: 2,
            labelStyle: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            tabs: [
              Tab(text: 'Pending'),
              Tab(text: 'Verified'),
              Tab(text: 'Rejected')
            ],
          ),
        ),
        Expanded(
            child: TabBarView(children: [
          _buildVerificationList('pending'),
          _buildVerificationList('verified'),
          _buildVerificationList('rejected'),
        ])),
      ]),
    );
  }

  Widget _buildVerificationList(String status) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('idVerificationStatus', isEqualTo: status)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting)
          return const Center(child: CircularProgressIndicator());
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty)
          return Center(
              child: Text('No $status verifications',
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.mediumGray)));
        return ListView.separated(
          padding: const EdgeInsets.all(28),
          itemCount: snapshot.data!.docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final doc = snapshot.data!.docs[index];
            return _VerificationCard(
                userId: doc.id,
                user: doc.data() as Map<String, dynamic>,
                status: status,
                onVerify: _verifyUser,
                onShowImage: _showFullImage);
          },
        );
      },
    );
  }

  void _showFullImage(BuildContext context, String imageUrl) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(children: [
              const Text('ID Photo',
                  style: TextStyle(
                      fontSize: 15,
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
                        size: 16, color: AppColors.mediumGray)),
              ),
            ]),
          ),
          Divider(height: 1, color: Colors.black.withOpacity(0.07)),
          ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(bottom: Radius.circular(16)),
              child: InteractiveViewer(child: Image.network(imageUrl))),
        ]),
      ),
    );
  }

  Future<void> _verifyUser(String userId, bool approved) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(userId).update({
        'idVerificationStatus': approved ? 'verified' : 'rejected',
        'discountRate': approved ? 0.20 : 0.0,
        'idVerifiedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(approved
              ? 'Approved — discount activated'
              : 'Rejected — no discount applied'),
          backgroundColor: approved ? AppColors.success : AppColors.error,
          behavior: SnackBarBehavior.floating,
        ));
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating));
    }
  }

  // ── Users ─────────────────────────────────────────────────────────────────

  Widget _buildUsersView() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        final docs = snapshot.data!.docs;
        return ListView.separated(
          padding: const EdgeInsets.all(28),
          itemCount: docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final user = docs[index].data() as Map<String, dynamic>;
            final userId = docs[index].id;
            final verStatus =
                user['idVerificationStatus'] as String? ?? 'not_required';
            final isBanned = user['isBanned'] ?? false;
            final isActive = user['isActive'] ?? true;
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: isBanned
                          ? AppColors.error.withOpacity(0.35)
                          : Colors.black.withOpacity(0.06))),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      _Avatar(name: user['fullName'] ?? 'U'),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(user['fullName'] ?? 'Unknown',
                                style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.darkGray),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                            Text(user['email'] ?? '',
                                style: const TextStyle(
                                    fontSize: 12, color: AppColors.mediumGray),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                          ])),
                      _VerBadge(status: verStatus),
                      const SizedBox(width: 8),
                      _TypeChip(
                          type: user['userType']?.toString() ?? 'regular'),
                    ]),
                    const SizedBox(height: 12),
                    Divider(height: 1, color: Colors.black.withOpacity(0.06)),
                    const SizedBox(height: 10),
                    Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          if (isBanned)
                            const _StatusBadge(
                                label: 'Banned', color: AppColors.error),
                          Row(mainAxisSize: MainAxisSize.min, children: [
                            Text(isActive ? 'Active' : 'Inactive',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: isActive
                                        ? AppColors.success
                                        : AppColors.mediumGray)),
                            const SizedBox(width: 4),
                            Switch(
                                value: isActive,
                                activeColor: AppColors.success,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                onChanged: isBanned
                                    ? null
                                    : (v) => _toggleUserStatus(userId, v)),
                          ]),
                          GestureDetector(
                            onTap: () => _confirmBanUser(userId,
                                user['fullName'] ?? 'this user', isBanned),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 7),
                              decoration: BoxDecoration(
                                  color: isBanned
                                      ? AppColors.mediumGray.withOpacity(0.08)
                                      : AppColors.error.withOpacity(0.06),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                      color: isBanned
                                          ? AppColors.mediumGray
                                              .withOpacity(0.4)
                                          : AppColors.error.withOpacity(0.4))),
                              child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                        isBanned
                                            ? Icons.lock_open_outlined
                                            : Icons.block_outlined,
                                        size: 13,
                                        color: isBanned
                                            ? AppColors.mediumGray
                                            : AppColors.error),
                                    const SizedBox(width: 5),
                                    Text(isBanned ? 'Unban' : 'Ban',
                                        style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: isBanned
                                                ? AppColors.mediumGray
                                                : AppColors.error)),
                                  ]),
                            ),
                          ),
                        ]),
                  ]),
            );
          },
        );
      },
    );
  }

  // ── Drivers ───────────────────────────────────────────────────────────────

  Widget _buildDriversView() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('drivers').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        final docs = snapshot.data!.docs;
        return ListView.separated(
          padding: const EdgeInsets.all(28),
          itemCount: docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final driver = docs[index].data() as Map<String, dynamic>;
            final driverId = docs[index].id;
            final approved = driver['isApproved'] ?? false;
            final isBanned = driver['isBanned'] ?? false;
            final isActive = driver['isActive'] ?? true;
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: isBanned
                          ? AppColors.error.withOpacity(0.35)
                          : Colors.black.withOpacity(0.06))),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      _Avatar(
                          name: driver['fullName'] ?? 'D',
                          color: AppColors.secondaryRed),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(driver['fullName'] ?? 'Unknown',
                                style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.darkGray),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                            Text(
                                '${driver['plateNumber'] ?? '—'}  ·  ⭐ ${driver['rating'] ?? 5.0}  ·  ${driver['totalTrips'] ?? 0} trips',
                                style: const TextStyle(
                                    fontSize: 12, color: AppColors.mediumGray),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                          ])),
                      if (!approved)
                        _ActionButton(
                            label: 'Approve',
                            color: AppColors.success,
                            onTap: () => _approveDriver(driverId))
                      else
                        const _TypeChip(type: 'approved'),
                    ]),
                    const SizedBox(height: 12),
                    Divider(height: 1, color: Colors.black.withOpacity(0.06)),
                    const SizedBox(height: 10),
                    Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          if (isBanned)
                            const _StatusBadge(
                                label: 'Banned', color: AppColors.error),
                          Row(mainAxisSize: MainAxisSize.min, children: [
                            Text(isActive ? 'Active' : 'Inactive',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: isActive
                                        ? AppColors.success
                                        : AppColors.mediumGray)),
                            const SizedBox(width: 4),
                            Switch(
                                value: isActive,
                                activeColor: AppColors.success,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                onChanged: isBanned
                                    ? null
                                    : (v) => _toggleDriverStatus(driverId, v)),
                          ]),
                          GestureDetector(
                            onTap: () => _confirmBanDriver(driverId,
                                driver['fullName'] ?? 'this driver', isBanned),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 7),
                              decoration: BoxDecoration(
                                  color: isBanned
                                      ? AppColors.mediumGray.withOpacity(0.08)
                                      : AppColors.error.withOpacity(0.06),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                      color: isBanned
                                          ? AppColors.mediumGray
                                              .withOpacity(0.4)
                                          : AppColors.error.withOpacity(0.4))),
                              child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                        isBanned
                                            ? Icons.lock_open_outlined
                                            : Icons.block_outlined,
                                        size: 13,
                                        color: isBanned
                                            ? AppColors.mediumGray
                                            : AppColors.error),
                                    const SizedBox(width: 5),
                                    Text(isBanned ? 'Unban' : 'Ban',
                                        style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: isBanned
                                                ? AppColors.mediumGray
                                                : AppColors.error)),
                                  ]),
                            ),
                          ),
                        ]),
                  ]),
            );
          },
        );
      },
    );
  }

  // ── Trips ─────────────────────────────────────────────────────────────────

  Widget _buildTripsView() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('trips')
          .orderBy('createdAt', descending: true)
          .limit(100)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        return ListView.separated(
          padding: const EdgeInsets.all(28),
          itemCount: snapshot.data!.docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final trip =
                snapshot.data!.docs[index].data() as Map<String, dynamic>;
            final tripId = snapshot.data!.docs[index].id;
            return Container(
              decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.black.withOpacity(0.06))),
              child: ExpansionTile(
                tilePadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                shape: const Border(),
                leading: _TripStatusDot(status: trip['status']),
                title: Text(
                    '${trip['pickupLocation']?['name'] ?? '—'} → ${trip['dropoffLocation']?['name'] ?? '—'}',
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.darkGray)),
                subtitle: Text(
                    '${trip['status'] ?? '—'}  ·  PHP ${(trip['totalFare'] as num?)?.toStringAsFixed(2) ?? '0.00'}',
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.mediumGray)),
                children: [
                  Divider(height: 1, color: Colors.black.withOpacity(0.06)),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _InfoRow('Trip ID', tripId),
                          _InfoRow('Distance',
                              '${(trip['distance'] as num?)?.toStringAsFixed(2) ?? '—'} km'),
                          _InfoRow('Duration',
                              '${trip['estimatedDuration'] ?? '—'} mins'),
                          if (trip['userId'] != null)
                            _InfoRow('User ID', trip['userId']),
                          if (trip['driverId'] != null)
                            _InfoRow('Driver ID', trip['driverId']),
                        ]),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ── Settings ──────────────────────────────────────────────────────────────

  Widget _buildSettingsView() {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('systemSettings')
          .doc('config')
          .snapshots(),
      builder: (context, snapshot) {
        final s = snapshot.data?.data() as Map<String, dynamic>?;
        return _SettingsForm(
          initialBaseFare: (s?['baseFare'] as num?)?.toDouble() ?? 15.00,
          initialPerKmRate: (s?['perKmRate'] as num?)?.toDouble() ?? 4.00,
          discounts: s?['discounts'] as Map<String, dynamic>?,
        );
      },
    );
  }

  // ── Support Tickets ───────────────────────────────────────────────────────

  Widget _buildSupportView() {
    return DefaultTabController(
      length: 2,
      child: Column(children: [
        Container(
          color: AppColors.white,
          child: const TabBar(
            labelColor: AppColors.secondaryRed,
            unselectedLabelColor: AppColors.mediumGray,
            indicatorColor: AppColors.secondaryRed,
            indicatorWeight: 2,
            labelStyle: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            tabs: [Tab(text: 'Open'), Tab(text: 'Resolved')],
          ),
        ),
        Expanded(
            child: TabBarView(children: [
          _buildTicketList('open'),
          _buildTicketList('resolved'),
        ])),
      ]),
    );
  }

  Widget _buildTicketList(String status) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('support_tickets')
          .where('status', isEqualTo: status)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting)
          return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline,
                    color: AppColors.error, size: 32),
                const SizedBox(height: 8),
                Text('Error: ${snapshot.error}',
                    style:
                        const TextStyle(fontSize: 12, color: AppColors.error),
                    textAlign: TextAlign.center),
              ],
            ),
          );
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
              child: Text('No $status tickets',
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.mediumGray)));
        }

        // Sort by createdAt in Dart to avoid needing a Firestore composite index
        final docs = snapshot.data!.docs.toList();
        docs.sort((a, b) {
          final aTime = (a.data() as Map<String, dynamic>)['createdAt'];
          final bTime = (b.data() as Map<String, dynamic>)['createdAt'];
          if (aTime == null || bTime == null) return 0;
          return (bTime as Timestamp).compareTo(aTime as Timestamp);
        });

        return ListView.separated(
          padding: const EdgeInsets.all(28),
          itemCount: docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final doc = docs[index];
            return _SupportTicketCard(
              ticketId: doc.id,
              ticket: doc.data() as Map<String, dynamic>,
              onResolve: status == 'open' ? () => _resolveTicket(doc.id) : null,
            );
          },
        );
      },
    );
  }

  Future<void> _resolveTicket(String ticketId) async {
    await FirebaseFirestore.instance
        .collection('support_tickets')
        .doc(ticketId)
        .update({
      'status': 'resolved',
      'resolvedAt': FieldValue.serverTimestamp(),
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Ticket marked as resolved'),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  Future<void> _toggleUserStatus(String userId, bool isActive) async {
    await FirebaseFirestore.instance.collection('users').doc(userId).update(
        {'isActive': isActive, 'updatedAt': FieldValue.serverTimestamp()});
  }

  Future<void> _toggleDriverStatus(String driverId, bool isActive) async {
    await FirebaseFirestore.instance.collection('drivers').doc(driverId).update(
        {'isActive': isActive, 'updatedAt': FieldValue.serverTimestamp()});
  }

  Future<void> _approveDriver(String driverId) async {
    await FirebaseFirestore.instance.collection('drivers').doc(driverId).update(
        {'isApproved': true, 'updatedAt': FieldValue.serverTimestamp()});
    if (mounted)
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Driver approved'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating));
  }

  Future<void> _confirmBanUser(
      String userId, String name, bool isBanned) async {
    final confirm = await _showBanDialog(name, isBanned);
    if (confirm != true) return;
    await FirebaseFirestore.instance.collection('users').doc(userId).update({
      'isBanned': !isBanned,
      'isActive': isBanned ? true : false,
      'updatedAt': FieldValue.serverTimestamp()
    });
    if (mounted)
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              isBanned ? '$name has been unbanned' : '$name has been banned'),
          backgroundColor: isBanned ? AppColors.success : AppColors.error,
          behavior: SnackBarBehavior.floating));
  }

  Future<void> _confirmBanDriver(
      String driverId, String name, bool isBanned) async {
    final confirm = await _showBanDialog(name, isBanned);
    if (confirm != true) return;
    await FirebaseFirestore.instance
        .collection('drivers')
        .doc(driverId)
        .update({
      'isBanned': !isBanned,
      'isActive': isBanned ? true : false,
      'updatedAt': FieldValue.serverTimestamp()
    });
    if (mounted)
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              isBanned ? '$name has been unbanned' : '$name has been banned'),
          backgroundColor: isBanned ? AppColors.success : AppColors.error,
          behavior: SnackBarBehavior.floating));
  }

  Future<bool?> _showBanDialog(String name, bool isBanned) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(isBanned ? 'Unban $name?' : 'Ban $name?',
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.darkGray)),
        content: Text(
            isBanned
                ? 'This will restore their access to the app.'
                : 'This will block their access to the app immediately.',
            style: const TextStyle(fontSize: 13, color: AppColors.mediumGray)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel',
                  style: TextStyle(color: AppColors.mediumGray))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(isBanned ? 'Unban' : 'Ban',
                  style: TextStyle(
                      color: isBanned ? AppColors.success : AppColors.error,
                      fontWeight: FontWeight.w700))),
        ],
      ),
    );
  }
}

// ─── Settings Form ────────────────────────────────────────────────────────

class _SettingsForm extends StatefulWidget {
  final double initialBaseFare;
  final double initialPerKmRate;
  final Map<String, dynamic>? discounts;
  const _SettingsForm(
      {required this.initialBaseFare,
      required this.initialPerKmRate,
      this.discounts});

  @override
  State<_SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends State<_SettingsForm> {
  late TextEditingController _baseFareController;
  late TextEditingController _perKmRateController;
  bool _saving = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _baseFareController = TextEditingController();
    _perKmRateController = TextEditingController();
  }

  @override
  void didUpdateWidget(_SettingsForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_initialized && widget.initialBaseFare > 0) {
      _baseFareController.text = widget.initialBaseFare.toStringAsFixed(2);
      _perKmRateController.text = widget.initialPerKmRate.toStringAsFixed(2);
      _initialized = true;
    }
  }

  @override
  void dispose() {
    _baseFareController.dispose();
    _perKmRateController.dispose();
    super.dispose();
  }

  Future<void> _saveFare() async {
    final baseFare = double.tryParse(_baseFareController.text);
    final perKmRate = double.tryParse(_perKmRateController.text);
    if (baseFare == null || perKmRate == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Please enter valid numbers'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating));
      return;
    }
    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance
          .collection('systemSettings')
          .doc('config')
          .set({
        'baseFare': baseFare,
        'perKmRate': perKmRate,
        'updatedAt': FieldValue.serverTimestamp()
      }, SetOptions(merge: true));
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Fare rates updated'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating));
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final discounts = widget.discounts;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('FARE',
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.mediumGray,
                letterSpacing: 0.8)),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.black.withOpacity(0.06))),
          child: Column(children: [
            _EditableFareRow(
                label: 'Base Fare',
                prefix: 'PHP ',
                controller: _baseFareController,
                showDivider: true),
            _EditableFareRow(
                label: 'Per KM Rate',
                prefix: 'PHP ',
                controller: _perKmRateController,
                showDivider: false),
          ]),
        ),
        const SizedBox(height: 14),
        _saving
            ? const Center(child: CircularProgressIndicator())
            : GestureDetector(
                onTap: _saveFare,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                      color: AppColors.secondaryRed,
                      borderRadius: BorderRadius.circular(10)),
                  alignment: Alignment.center,
                  child: const Text('Save Fare Rates',
                      style: TextStyle(
                          color: AppColors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700)),
                ),
              ),
        const SizedBox(height: 28),
        _SettingsSection(title: 'Discounts', items: [
          _SettingItem(
              'Student', '${((discounts?['student'] ?? 0.20) * 100).toInt()}%'),
          _SettingItem(
              'PWD', '${((discounts?['pwd'] ?? 0.20) * 100).toInt()}%'),
          _SettingItem(
              'Senior', '${((discounts?['senior'] ?? 0.20) * 100).toInt()}%'),
        ]),
      ]),
    );
  }
}

class _EditableFareRow extends StatelessWidget {
  final String label;
  final String prefix;
  final TextEditingController controller;
  final bool showDivider;
  const _EditableFareRow(
      {required this.label,
      required this.prefix,
      required this.controller,
      required this.showDivider});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Row(children: [
          Expanded(
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 14, color: AppColors.darkGray))),
          SizedBox(
            width: 110,
            child: TextField(
              controller: controller,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              textAlign: TextAlign.right,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.darkGray),
              decoration: InputDecoration(
                  prefixText: prefix,
                  prefixStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.mediumGray),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12)),
            ),
          ),
        ]),
      ),
      if (showDivider)
        Divider(height: 1, color: Colors.black.withOpacity(0.06)),
    ]);
  }
}

// ─── Support Ticket Card ──────────────────────────────────────────────────

class _SupportTicketCard extends StatelessWidget {
  final String ticketId;
  final Map<String, dynamic> ticket;
  final VoidCallback? onResolve;
  const _SupportTicketCard(
      {required this.ticketId, required this.ticket, this.onResolve});

  Color get _categoryColor {
    switch (ticket['category']) {
      case 'trip':
        return AppColors.primaryBlue;
      case 'payment':
        return AppColors.success;
      case 'account':
        return AppColors.warning;
      case 'driver':
        return AppColors.secondaryRed;
      case 'app':
        return AppColors.info;
      default:
        return AppColors.mediumGray;
    }
  }

  IconData get _categoryIcon {
    switch (ticket['category']) {
      case 'trip':
        return Icons.route_outlined;
      case 'payment':
        return Icons.payments_outlined;
      case 'account':
        return Icons.person_outline;
      case 'driver':
        return Icons.two_wheeler;
      case 'app':
        return Icons.bug_report_outlined;
      default:
        return Icons.help_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDriver = ticket['userType'] == 'driver';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.black.withOpacity(0.06))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: _categoryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8)),
              child: Icon(_categoryIcon, size: 16, color: _categoryColor)),
          const SizedBox(width: 10),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(ticket['userName'] ?? 'Unknown',
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.darkGray)),
                Text(ticket['userEmail'] ?? '',
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.mediumGray)),
              ])),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
                color: isDriver
                    ? AppColors.secondaryRed.withOpacity(0.08)
                    : AppColors.primaryBlue.withOpacity(0.08),
                borderRadius: BorderRadius.circular(6)),
            child: Text(isDriver ? 'DRIVER' : 'COMMUTER',
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: isDriver
                        ? AppColors.secondaryRed
                        : AppColors.primaryBlue,
                    letterSpacing: 0.4)),
          ),
        ]),
        const SizedBox(height: 12),
        Divider(height: 1, color: Colors.black.withOpacity(0.06)),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
              color: _categoryColor.withOpacity(0.08),
              borderRadius: BorderRadius.circular(6)),
          child: Text((ticket['category'] as String? ?? 'other').toUpperCase(),
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: _categoryColor,
                  letterSpacing: 0.5)),
        ),
        const SizedBox(height: 10),
        Text(ticket['message'] ?? '',
            style: const TextStyle(
                fontSize: 13, color: AppColors.darkGray, height: 1.5)),
        if (onResolve != null) ...[
          const SizedBox(height: 14),
          GestureDetector(
            onTap: onResolve,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 11),
              decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.07),
                  borderRadius: BorderRadius.circular(9),
                  border:
                      Border.all(color: AppColors.success.withOpacity(0.3))),
              alignment: Alignment.center,
              child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_circle_outline,
                        size: 15, color: AppColors.success),
                    SizedBox(width: 6),
                    Text('Mark as Resolved',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.success)),
                  ]),
            ),
          ),
        ],
      ]),
    );
  }
}

// ─── Reusable widgets ─────────────────────────────────────────────────────

class _NavItem {
  final IconData icon;
  final String label;
  const _NavItem({required this.icon, required this.label});
}

class _StatCardData {
  final String label;
  final Stream<QuerySnapshot> stream;
  final String Function(AsyncSnapshot<QuerySnapshot>) valueBuilder;
  final Color accent;
  const _StatCardData(
      {required this.label,
      required this.stream,
      required this.valueBuilder,
      required this.accent});
}

class _StatCard extends StatelessWidget {
  final String label;
  final Stream<QuerySnapshot> stream;
  final String Function(AsyncSnapshot<QuerySnapshot>) valueBuilder;
  final Color accent;
  const _StatCard(
      {required this.label,
      required this.stream,
      required this.valueBuilder,
      required this.accent});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.black.withOpacity(0.06))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppColors.mediumGray,
                letterSpacing: 0.4)),
        const SizedBox(height: 8),
        StreamBuilder<QuerySnapshot>(
            stream: stream,
            builder: (context, snap) => Text(valueBuilder(snap),
                style: TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w700, color: accent))),
      ]),
    );
  }
}

class _AlertBanner extends StatelessWidget {
  final String message;
  final VoidCallback onTap;
  const _AlertBanner({required this.message, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
          color: AppColors.warning.withOpacity(0.07),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.warning.withOpacity(0.35))),
      child: Row(children: [
        const Icon(Icons.info_outline, color: AppColors.warning, size: 16),
        const SizedBox(width: 10),
        Expanded(
            child: Text(message,
                style:
                    const TextStyle(fontSize: 13, color: AppColors.darkGray))),
        GestureDetector(
            onTap: onTap,
            child: const Text('Review →',
                style: TextStyle(
                    color: AppColors.warning,
                    fontWeight: FontWeight.w600,
                    fontSize: 13))),
      ]),
    );
  }
}

class _MinimalTable extends StatelessWidget {
  final List<String> headers;
  final List<List<String>> rows;
  final int? statusCol;
  const _MinimalTable(
      {required this.headers, required this.rows, this.statusCol});

  @override
  Widget build(BuildContext context) {
    const double statusWidth = 90;
    return Container(
      decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.black.withOpacity(0.06))),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
              children: List.generate(headers.length, (i) {
            if (i == statusCol)
              return SizedBox(
                  width: statusWidth,
                  child: Text(headers[i].toUpperCase(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.mediumGray,
                          letterSpacing: 0.8)));
            return Expanded(
                child: Text(headers[i].toUpperCase(),
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.mediumGray,
                        letterSpacing: 0.8)));
          })),
        ),
        Divider(height: 1, color: Colors.black.withOpacity(0.06)),
        ...rows.map((row) => Column(children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                    children: List.generate(row.length, (i) {
                  if (i == statusCol)
                    return SizedBox(
                        width: statusWidth,
                        child: _TripStatusChip(status: row[i]));
                  return Expanded(
                      child: Text(row[i],
                          style: const TextStyle(
                              fontSize: 13, color: AppColors.darkGray),
                          overflow: TextOverflow.ellipsis));
                })),
              ),
              Divider(height: 1, color: Colors.black.withOpacity(0.06)),
            ])),
      ]),
    );
  }
}

class _VerificationCard extends StatelessWidget {
  final String userId;
  final Map<String, dynamic> user;
  final String status;
  final Future<void> Function(String, bool) onVerify;
  final void Function(BuildContext, String) onShowImage;
  const _VerificationCard(
      {required this.userId,
      required this.user,
      required this.status,
      required this.onVerify,
      required this.onShowImage});

  @override
  Widget build(BuildContext context) {
    final idImageUrl = user['idImageUrl'] as String?;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.black.withOpacity(0.06))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          _Avatar(name: user['fullName'] ?? 'U'),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(user['fullName'] ?? 'Unknown',
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.darkGray)),
                Text(user['email'] ?? '',
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.mediumGray)),
              ])),
          _TypeChip(type: user['userType']?.toString() ?? 'regular'),
        ]),
        const SizedBox(height: 14),
        if (idImageUrl != null)
          GestureDetector(
            onTap: () => onShowImage(context, idImageUrl),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                idImageUrl,
                height: 160,
                width: double.infinity,
                fit: BoxFit.cover,
                loadingBuilder: (ctx, child, progress) {
                  if (progress == null) return child;
                  return Container(
                      height: 160,
                      color: const Color(0xFFF3F3F3),
                      child: const Center(child: CircularProgressIndicator()));
                },
                errorBuilder: (ctx, e, s) => Container(
                    height: 160,
                    color: const Color(0xFFF3F3F3),
                    child: const Center(
                        child: Icon(Icons.broken_image,
                            color: AppColors.mediumGray, size: 32))),
              ),
            ),
          )
        else
          Container(
              height: 80,
              decoration: BoxDecoration(
                  color: const Color(0xFFF3F3F3),
                  borderRadius: BorderRadius.circular(10)),
              child: const Center(
                  child: Text('No ID uploaded',
                      style: TextStyle(
                          fontSize: 13, color: AppColors.mediumGray)))),
        if (status == 'pending') ...[
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
                child: _ActionButton(
                    label: 'Approve',
                    color: AppColors.success,
                    onTap: () => onVerify(userId, true))),
            const SizedBox(width: 10),
            Expanded(
                child: _ActionButton(
                    label: 'Reject',
                    color: AppColors.error,
                    outlined: true,
                    onTap: () => onVerify(userId, false))),
          ]),
        ],
        if (status == 'rejected') ...[
          const SizedBox(height: 12),
          _ActionButton(
              label: 'Approve Anyway',
              color: AppColors.success,
              onTap: () => onVerify(userId, true),
              fullWidth: true),
        ],
      ]),
    );
  }
}

class _Avatar extends StatelessWidget {
  final String name;
  final Color color;
  const _Avatar({required this.name, this.color = AppColors.primaryBlue});

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
        radius: 18,
        backgroundColor: color.withOpacity(0.10),
        child: Text(name[0].toUpperCase(),
            style: TextStyle(
                color: color, fontSize: 14, fontWeight: FontWeight.w700)));
  }
}

class _StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  const _StatusBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: color.withOpacity(0.35))),
      child: Text(label.toUpperCase(),
          style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: color,
              letterSpacing: 0.5)),
    );
  }
}

class _TypeChip extends StatelessWidget {
  final String type;
  const _TypeChip({required this.type});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
          color: const Color(0xFFF3F3F3),
          borderRadius: BorderRadius.circular(6)),
      child: Text(type.toUpperCase(),
          style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.mediumGray,
              letterSpacing: 0.5)),
    );
  }
}

class _VerBadge extends StatelessWidget {
  final String status;
  const _VerBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    IconData icon;
    switch (status) {
      case 'verified':
        color = AppColors.success;
        icon = Icons.verified_outlined;
        break;
      case 'rejected':
        color = AppColors.error;
        icon = Icons.cancel_outlined;
        break;
      case 'pending':
        color = AppColors.warning;
        icon = Icons.hourglass_empty;
        break;
      default:
        color = AppColors.mediumGray;
        icon = Icons.remove;
    }
    return Icon(icon, size: 18, color: color);
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool outlined;
  final bool fullWidth;
  const _ActionButton(
      {required this.label,
      required this.color,
      required this.onTap,
      this.outlined = false,
      this.fullWidth = false});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: fullWidth ? double.infinity : null,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        decoration: BoxDecoration(
            color: outlined ? Colors.transparent : color,
            borderRadius: BorderRadius.circular(9),
            border: outlined ? Border.all(color: color) : null),
        alignment: Alignment.center,
        child: Text(label,
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: outlined ? color : AppColors.white)),
      ),
    );
  }
}

class _TripStatusDot extends StatelessWidget {
  final String? status;
  const _TripStatusDot({this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (status) {
      case 'completed':
        color = AppColors.success;
        break;
      case 'in_progress':
        color = AppColors.info;
        break;
      case 'accepted':
        color = AppColors.warning;
        break;
      case 'cancelled':
        color = AppColors.error;
        break;
      default:
        color = AppColors.mediumGray;
    }
    return Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle));
  }
}

class _TripStatusChip extends StatelessWidget {
  final String status;
  const _TripStatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (status) {
      case 'completed':
        color = AppColors.success;
        break;
      case 'in_progress':
        color = AppColors.info;
        break;
      case 'cancelled':
        color = AppColors.error;
        break;
      default:
        color = AppColors.mediumGray;
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(6)),
      child: Text(status,
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
              letterSpacing: 0.3)),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [
        SizedBox(
            width: 90,
            child: Text(label,
                style: const TextStyle(
                    fontSize: 12, color: AppColors.mediumGray))),
        Expanded(
            child: Text(value,
                style:
                    const TextStyle(fontSize: 12, color: AppColors.darkGray))),
      ]),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  final String title;
  final List<_SettingItem> items;
  const _SettingsSection({required this.title, required this.items});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title.toUpperCase(),
          style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.mediumGray,
              letterSpacing: 0.8)),
      const SizedBox(height: 10),
      Container(
        decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.black.withOpacity(0.06))),
        child: Column(
            children: items
                .map((item) => Column(children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(item.label,
                                  style: const TextStyle(
                                      fontSize: 14, color: AppColors.darkGray)),
                              Text(item.value,
                                  style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.darkGray)),
                            ]),
                      ),
                      if (item != items.last)
                        Divider(
                            height: 1, color: Colors.black.withOpacity(0.06)),
                    ]))
                .toList()),
      ),
    ]);
  }
}

class _SettingItem {
  final String label;
  final String value;
  const _SettingItem(this.label, this.value);
}
