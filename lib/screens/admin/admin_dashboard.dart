import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../auth/logout_splash_screen.dart';
import '../../utils/app_theme.dart';

// ─── Design Tokens ────────────────────────────────────────────────────────────

class _T {
  // Canvas & surface
  static const canvas = Color(0xFFF5F6F8);
  static const surface = Color(0xFFFFFFFF);
  static const border = Color(0xFFE8EAED);
  static const borderStrong = Color(0xFFD1D5DB);

  // Text
  static const textPrimary = Color(0xFF0F1117);
  static const textSecondary = Color(0xFF6B7280);
  static const textTertiary = Color(0xFF9CA3AF);

  // Accents (reuse existing)
  static const red = AppColors.secondaryRed;
  static const blue = AppColors.primaryBlue;
  static const green = AppColors.success;
  static const amber = AppColors.warning;
  static const slate = Color(0xFF64748B);

  // Type scale
  static const TextStyle display = TextStyle(
      fontSize: 22,
      fontWeight: FontWeight.w700,
      color: textPrimary,
      letterSpacing: -0.5,
      height: 1.2);
  static const TextStyle heading = TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w600,
      color: textPrimary,
      letterSpacing: -0.2);
  static const TextStyle subhead =
      TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: textPrimary);
  static const TextStyle label = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w600,
      color: textSecondary,
      letterSpacing: 0.6);
  static const TextStyle body = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w400,
      color: textSecondary,
      height: 1.5);
  static const TextStyle mono = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      fontFamily: 'monospace',
      color: textSecondary);
}

// ─── Admin Dashboard ──────────────────────────────────────────────────────────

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
    _NavItem(icon: Icons.two_wheeler, label: 'Drivers'),
    _NavItem(icon: Icons.route_outlined, label: 'Trips'),
    _NavItem(icon: Icons.tune_rounded, label: 'Fare Rate'),
    _NavItem(icon: Icons.headset_mic_outlined, label: 'Support'),
    _NavItem(icon: Icons.campaign_rounded, label: 'Bulletin'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _T.canvas,
      appBar: AppBar(
        backgroundColor: _T.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: _T.textPrimary),
        title: Row(children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('TaraTrike Admin',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _T.textPrimary,
                    fontFamily: AppTheme.brandingFont(fontSize: 13).fontFamily,
                    letterSpacing: -0.2,
                  )),
              Text(_navItems[_selectedIndex].label,
                  style: const TextStyle(
                      fontSize: 11,
                      color: _T.textSecondary,
                      fontWeight: FontWeight.w400)),
            ],
          ),
        ]),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: _T.border),
        ),
      ),
      drawer: _AppDrawer(
        items: _navItems,
        selectedIndex: _selectedIndex,
        onSelect: (i) {
          setState(() => _selectedIndex = i);
          Navigator.pop(context);
        },
        onLogout: () async {
          Navigator.pop(context);
          await FirebaseAuth.instance.signOut();
          if (context.mounted) {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const LogoutSplashScreen()),
              (route) => false,
            );
          }
        },
      ),
      body: _buildContent(),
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
      case 7:
        return _buildBulletinView();
      default:
        return _buildOverviewView();
    }
  }

  // ── Overview ──────────────────────────────────────────────────────────────

  Widget _buildOverviewView() {
    final isWide = MediaQuery.of(context).size.width > 600;
    final stats = [
      _StatDef(
          label: 'Total Users',
          color: _T.blue,
          stream: FirebaseFirestore.instance.collection('users').snapshots(),
          valueBuilder: (s) => '${s.data?.docs.length ?? 0}'),
      _StatDef(
          label: 'Drivers',
          color: _T.red,
          stream: FirebaseFirestore.instance.collection('drivers').snapshots(),
          valueBuilder: (s) => '${s.data?.docs.length ?? 0}'),
      _StatDef(
          label: 'Active Trips',
          color: _T.amber,
          stream: FirebaseFirestore.instance.collection('trips').where('status',
              whereIn: ['pending', 'accepted', 'in_progress']).snapshots(),
          valueBuilder: (s) => '${s.data?.docs.length ?? 0}'),
      _StatDef(
          label: 'Revenue',
          color: _T.green,
          stream: FirebaseFirestore.instance
              .collection('trips')
              .where('status', isEqualTo: 'completed')
              .snapshots(),
          valueBuilder: (s) {
            double t = 0;
            for (var d in s.data?.docs ?? []) {
              t += ((d.data() as Map<String, dynamic>)['totalFare'] ?? 0.0);
            }
            return 'PHP ${t.toStringAsFixed(0)}';
          }),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Stat row
          if (isWide)
            Row(
              children: stats
                  .asMap()
                  .entries
                  .map((e) => Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                              right: e.key < stats.length - 1 ? 14 : 0),
                          child: _StatCard(def: e.value),
                        ),
                      ))
                  .toList(),
            )
          else
            Column(children: [
              Row(children: [
                Expanded(child: _StatCard(def: stats[0])),
                const SizedBox(width: 12),
                Expanded(child: _StatCard(def: stats[1])),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _StatCard(def: stats[2])),
                const SizedBox(width: 12),
                Expanded(child: _StatCard(def: stats[3])),
              ]),
            ]),

          const SizedBox(height: 20),

          // Pending alert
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
                      '$count ID verification${count > 1 ? 's' : ''} awaiting review',
                  onTap: () => setState(() => _selectedIndex = 1),
                ),
              );
            },
          ),

          _SectionHeader('Recent Trips'),
          const SizedBox(height: 10),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('trips')
                .orderBy('createdAt', descending: true)
                .limit(8)
                .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const _Loader();
              return _CleanTable(
                headers: const ['Route', 'Fare', 'Status'],
                rows: snapshot.data!.docs.map((doc) {
                  final t = doc.data() as Map<String, dynamic>;
                  return <String>[
                    '${t['pickupLocation']?['name'] ?? '—'} → ${t['dropoffLocation']?['name'] ?? '—'}',
                    '₱${(t['totalFare'] as num?)?.toStringAsFixed(2) ?? '0.00'}',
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
        _TabBar(tabs: const ['Pending', 'Verified', 'Rejected']),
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
          return const _Loader();
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty)
          return _EmptyState('No $status verifications');
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(28, 20, 28, 28),
          itemCount: snapshot.data!.docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final doc = snapshot.data!.docs[index];
            return _VerificationCard(
              userId: doc.id,
              user: doc.data() as Map<String, dynamic>,
              status: status,
              onVerify: _verifyUser,
              onShowImage: _showFullImage,
            );
          },
        );
      },
    );
  }

  void _showFullImage(BuildContext context, String imageUrl) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
            child: Row(children: [
              Text('ID Photo', style: _T.heading),
              const Spacer(),
              _IconBtn(icon: Icons.close, onTap: () => Navigator.pop(context)),
            ]),
          ),
          const Divider(height: 1, color: _T.border),
          ClipRRect(
            borderRadius:
                const BorderRadius.vertical(bottom: Radius.circular(12)),
            child: InteractiveViewer(child: Image.network(imageUrl)),
          ),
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
      if (mounted)
        _toast(approved ? 'Approved — discount activated' : 'Rejected',
            approved ? _T.green : _T.red);
    } catch (e) {
      if (mounted) _toast('Error: $e', _T.red);
    }
  }

  // ── Users ─────────────────────────────────────────────────────────────────

  Widget _buildUsersView() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const _Loader();
        final docs = snapshot.data!.docs;
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(28, 20, 28, 28),
          itemCount: docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final user = docs[index].data() as Map<String, dynamic>;
            final userId = docs[index].id;
            final verStatus =
                user['idVerificationStatus'] as String? ?? 'not_required';
            final isBanned = user['isBanned'] ?? false;
            final isActive = user['isActive'] ?? true;
            return _PersonRow(
              name: user['fullName'] ?? 'Unknown',
              sub: user['email'] ?? '',
              tag: user['userType']?.toString() ?? 'regular',
              verStatus: verStatus,
              isBanned: isBanned,
              isActive: isActive,
              onToggleActive:
                  isBanned ? null : (v) => _toggleUserStatus(userId, v),
              onBan: () => _confirmBanUser(
                  userId, user['fullName'] ?? 'this user', isBanned),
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
        if (!snapshot.hasData) return const _Loader();
        final docs = snapshot.data!.docs;
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(28, 20, 28, 28),
          itemCount: docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final driver = docs[index].data() as Map<String, dynamic>;
            final driverId = docs[index].id;
            final approved = driver['isApproved'] ?? false;
            final isBanned = driver['isBanned'] ?? false;
            final isActive = driver['isActive'] ?? true;
            return _DriverRow(
              driver: driver,
              approved: approved,
              isBanned: isBanned,
              isActive: isActive,
              onApprove: () => _approveDriver(driverId),
              onToggleActive:
                  isBanned ? null : (v) => _toggleDriverStatus(driverId, v),
              onBan: () => _confirmBanDriver(
                  driverId, driver['fullName'] ?? 'this driver', isBanned),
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
        if (!snapshot.hasData) return const _Loader();
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(28, 20, 28, 28),
          itemCount: snapshot.data!.docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 6),
          itemBuilder: (context, index) {
            final trip =
                snapshot.data!.docs[index].data() as Map<String, dynamic>;
            final tripId = snapshot.data!.docs[index].id;
            return _TripRow(trip: trip, tripId: tripId);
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

  // ── Support ───────────────────────────────────────────────────────────────

  Widget _buildSupportView() {
    return DefaultTabController(
      length: 2,
      child: Column(children: [
        _TabBar(tabs: const ['Open', 'Resolved']),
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
          return const _Loader();
        if (snapshot.hasError)
          return _EmptyState('Error: ${snapshot.error}', isError: true);
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty)
          return _EmptyState('No $status tickets');
        final docs = snapshot.data!.docs.toList();
        docs.sort((a, b) {
          final aT = (a.data() as Map<String, dynamic>)['createdAt'];
          final bT = (b.data() as Map<String, dynamic>)['createdAt'];
          if (aT == null || bT == null) return 0;
          return (bT as Timestamp).compareTo(aT as Timestamp);
        });
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(28, 20, 28, 28),
          itemCount: docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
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
    if (mounted) _toast('Ticket marked as resolved', _T.green);
  }

  // ── Bulletin ──────────────────────────────────────────────────────────────

  Widget _buildBulletinView() {
    final titleController = TextEditingController();
    final bodyController = TextEditingController();

    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('announcements')
          .doc('bulletin')
          .get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting)
          return const _Loader();
        if (snapshot.hasData && snapshot.data!.exists) {
          final data = snapshot.data!.data() as Map<String, dynamic>;
          titleController.text = data['title'] ?? '';
          bodyController.text = data['body'] ?? '';
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 24, 28, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionHeader('Bulletin Board'),
              const SizedBox(height: 4),
              Text('Appears as the first slide in the driver app carousel.',
                  style: _T.body),
              const SizedBox(height: 20),
              _Surface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _FieldLabel('Title'),
                    const SizedBox(height: 6),
                    _CleanField(
                        controller: titleController,
                        hint: 'e.g. System Maintenance'),
                    const SizedBox(height: 16),
                    _FieldLabel('Message'),
                    const SizedBox(height: 6),
                    _CleanField(
                        controller: bodyController,
                        hint: 'Type your announcement…',
                        maxLines: 4),
                    const SizedBox(height: 20),
                    _PrimaryBtn(
                      label: 'Save Bulletin',
                      onTap: () async {
                        final title = titleController.text.trim();
                        final body = bodyController.text.trim();
                        if (title.isEmpty || body.isEmpty) {
                          _toast('Please fill in both fields.', _T.amber);
                          return;
                        }
                        await FirebaseFirestore.instance
                            .collection('announcements')
                            .doc('bulletin')
                            .set({
                          'title': title,
                          'body': body,
                          'updatedAt': FieldValue.serverTimestamp(),
                        });
                        if (mounted) _toast('Bulletin updated.', _T.green);
                      },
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

  // ── Helpers ───────────────────────────────────────────────────────────────

  void _toast(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      margin: const EdgeInsets.all(16),
      duration: const Duration(seconds: 2),
    ));
  }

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
    if (mounted) _toast('Driver approved', _T.green);
  }

  Future<void> _confirmBanUser(
      String userId, String name, bool isBanned) async {
    final confirm = await _showBanDialog(name, isBanned);
    if (confirm != true) return;
    await FirebaseFirestore.instance.collection('users').doc(userId).update({
      'isBanned': !isBanned,
      'isActive': isBanned ? true : false,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    if (mounted)
      _toast(isBanned ? '$name unbanned' : '$name banned',
          isBanned ? _T.green : _T.red);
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
      'updatedAt': FieldValue.serverTimestamp(),
    });
    if (mounted)
      _toast(isBanned ? '$name unbanned' : '$name banned',
          isBanned ? _T.green : _T.red);
  }

  Future<bool?> _showBanDialog(String name, bool isBanned) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: _T.surface,
        title: Text(isBanned ? 'Unban $name?' : 'Ban $name?',
            style: _T.heading.copyWith(fontSize: 16)),
        content: Text(
            isBanned
                ? 'This will restore their access.'
                : 'This will block their access immediately.',
            style: _T.body),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('Cancel', style: TextStyle(color: _T.textSecondary))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(isBanned ? 'Unban' : 'Ban',
                  style: TextStyle(
                      color: isBanned ? _T.green : _T.red,
                      fontWeight: FontWeight.w700))),
        ],
      ),
    );
  }
}

// ─── App Drawer ───────────────────────────────────────────────────────────────

class _AppDrawer extends StatelessWidget {
  final List<_NavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onLogout;

  const _AppDrawer({
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: _T.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      child: Column(
        children: [
          // Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 52, 20, 18),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: _T.border)),
            ),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('TaraTrike',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _T.textPrimary,
                    fontFamily: AppTheme.brandingFont(fontSize: 15).fontFamily,
                    letterSpacing: -0.3,
                  )),
              const Text('Admin Panel',
                  style: TextStyle(fontSize: 11, color: _T.textSecondary)),
            ]),
          ),

          const SizedBox(height: 8),

          // Nav items
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              children: List.generate(items.length, (i) {
                final item = items[i];
                Widget tile = _DrawerTile(
                  icon: item.icon,
                  label: item.label,
                  selected: selectedIndex == i,
                  onTap: () => onSelect(i),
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
                        if ((snapshot.data?.docs.length ?? 0) == 0)
                          return const SizedBox();
                        return Positioned(
                            right: 14,
                            top: 14,
                            child: Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                    color: _T.red, shape: BoxShape.circle)));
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
                        if ((snapshot.data?.docs.length ?? 0) == 0)
                          return const SizedBox();
                        return Positioned(
                            right: 14,
                            top: 14,
                            child: Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                    color: _T.amber, shape: BoxShape.circle)));
                      },
                    ),
                  ]);
                }

                return tile;
              }),
            ),
          ),

          // Logout
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: _T.border)),
            ),
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 20),
            child: _DrawerTile(
              icon: Icons.logout_rounded,
              label: 'Logout',
              selected: false,
              onTap: onLogout,
              isLogout: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _DrawerTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool isLogout;

  const _DrawerTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.isLogout = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isLogout
        ? _T.textSecondary
        : selected
            ? _T.red
            : _T.textSecondary;
    final bg = selected ? _T.red.withOpacity(0.06) : Colors.transparent;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        margin: const EdgeInsets.symmetric(vertical: 1),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
        child: Row(children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 12),
          Text(label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                color: selected ? _T.textPrimary : _T.textSecondary,
              )),
        ]),
      ),
    );
  }
}

// ─── Stat Card ────────────────────────────────────────────────────────────────

class _StatDef {
  final String label;
  final Color color;
  final Stream<QuerySnapshot> stream;
  final String Function(AsyncSnapshot<QuerySnapshot>) valueBuilder;
  const _StatDef(
      {required this.label,
      required this.color,
      required this.stream,
      required this.valueBuilder});
}

class _StatCard extends StatelessWidget {
  final _StatDef def;
  const _StatCard({required this.def});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      decoration: BoxDecoration(
        color: _T.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _T.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
                width: 8,
                height: 8,
                decoration:
                    BoxDecoration(color: def.color, shape: BoxShape.circle)),
            const SizedBox(width: 7),
            Text(def.label, style: _T.label),
          ]),
          const SizedBox(height: 10),
          StreamBuilder<QuerySnapshot>(
            stream: def.stream,
            builder: (context, snap) => Text(def.valueBuilder(snap),
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: _T.textPrimary,
                  letterSpacing: -1,
                  height: 1,
                )),
          ),
        ],
      ),
    );
  }
}

// ─── Alert Banner ─────────────────────────────────────────────────────────────

class _AlertBanner extends StatelessWidget {
  final String message;
  final VoidCallback onTap;
  const _AlertBanner({required this.message, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: _T.amber.withOpacity(0.06),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _T.amber.withOpacity(0.3)),
      ),
      child: Row(children: [
        Icon(Icons.info_outline_rounded, color: _T.amber, size: 15),
        const SizedBox(width: 9),
        Expanded(
            child:
                Text(message, style: _T.body.copyWith(color: _T.textPrimary))),
        GestureDetector(
          onTap: onTap,
          child: Text('Review →',
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w700, color: _T.amber)),
        ),
      ]),
    );
  }
}

// ─── Clean Table ──────────────────────────────────────────────────────────────

class _CleanTable extends StatelessWidget {
  final List<String> headers;
  final List<List<String>> rows;
  final int? statusCol;
  const _CleanTable(
      {required this.headers, required this.rows, this.statusCol});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _T.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _T.border),
      ),
      child: Column(
        children: [
          // Header row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: List.generate(headers.length, (i) {
                if (i == statusCol)
                  return SizedBox(
                      width: 88, child: Text(headers[i], style: _T.label));
                return Expanded(child: Text(headers[i], style: _T.label));
              }),
            ),
          ),
          Container(height: 1, color: _T.border),
          ...rows.map((row) => Column(children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                  child: Row(
                    children: List.generate(row.length, (i) {
                      if (i == statusCol)
                        return SizedBox(
                            width: 88, child: _StatusPill(status: row[i]));
                      return Expanded(
                        child: Text(row[i],
                            style: _T.subhead, overflow: TextOverflow.ellipsis),
                      );
                    }),
                  ),
                ),
                Container(height: 1, color: _T.border.withOpacity(0.6)),
              ])),
        ],
      ),
    );
  }
}

// ─── Person / User Row ────────────────────────────────────────────────────────

class _PersonRow extends StatelessWidget {
  final String name, sub, tag, verStatus;
  final bool isBanned, isActive;
  final ValueChanged<bool>? onToggleActive;
  final VoidCallback onBan;

  const _PersonRow({
    required this.name,
    required this.sub,
    required this.tag,
    required this.verStatus,
    required this.isBanned,
    required this.isActive,
    required this.onToggleActive,
    required this.onBan,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: _T.surface,
        borderRadius: BorderRadius.circular(10),
        border:
            Border.all(color: isBanned ? _T.red.withOpacity(0.3) : _T.border),
      ),
      child: Row(
        children: [
          _InitialsAvatar(name: name, color: _T.blue),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: _T.subhead, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 2),
              Text(sub,
                  style: _T.body.copyWith(fontSize: 12),
                  overflow: TextOverflow.ellipsis),
            ],
          )),
          const SizedBox(width: 8),
          _VerIcon(status: verStatus),
          const SizedBox(width: 8),
          _Chip(label: tag, color: _T.slate),
          const SizedBox(width: 12),
          Switch(
            value: isActive,
            activeColor: _T.green,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onChanged: onToggleActive,
          ),
          const SizedBox(width: 8),
          _GhostBtn(
            label: isBanned ? 'Unban' : 'Ban',
            color: isBanned ? _T.green : _T.red,
            onTap: onBan,
          ),
        ],
      ),
    );
  }
}

// ─── Driver Row ───────────────────────────────────────────────────────────────

class _DriverRow extends StatelessWidget {
  final Map<String, dynamic> driver;
  final bool approved, isBanned, isActive;
  final VoidCallback onApprove, onBan;
  final ValueChanged<bool>? onToggleActive;

  const _DriverRow({
    required this.driver,
    required this.approved,
    required this.isBanned,
    required this.isActive,
    required this.onApprove,
    required this.onBan,
    required this.onToggleActive,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: _T.surface,
        borderRadius: BorderRadius.circular(10),
        border:
            Border.all(color: isBanned ? _T.red.withOpacity(0.3) : _T.border),
      ),
      child: Row(
        children: [
          _InitialsAvatar(name: driver['fullName'] ?? 'D', color: _T.red),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(driver['fullName'] ?? 'Unknown',
                  style: _T.subhead, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 2),
              Text(
                '${driver['plateNumber'] ?? '—'}  ·  ★ ${driver['rating'] ?? 5.0}  ·  ${driver['totalTrips'] ?? 0} trips',
                style: _T.body.copyWith(fontSize: 12),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          )),
          const SizedBox(width: 8),
          if (!approved)
            _GhostBtn(label: 'Approve', color: _T.green, onTap: onApprove)
          else
            _Chip(label: 'Approved', color: _T.green),
          const SizedBox(width: 8),
          Switch(
            value: isActive,
            activeColor: _T.green,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onChanged: onToggleActive,
          ),
          const SizedBox(width: 8),
          _GhostBtn(
            label: isBanned ? 'Unban' : 'Ban',
            color: isBanned ? _T.green : _T.red,
            onTap: onBan,
          ),
        ],
      ),
    );
  }
}

// ─── Trip Row ─────────────────────────────────────────────────────────────────

class _TripRow extends StatelessWidget {
  final Map<String, dynamic> trip;
  final String tripId;
  const _TripRow({required this.trip, required this.tripId});

  @override
  Widget build(BuildContext context) {
    final status = trip['status'] as String? ?? 'unknown';
    return Container(
      decoration: BoxDecoration(
        color: _T.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _T.border),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          shape: const Border(),
          leading: _TripDot(status: status),
          title: Text(
            '${trip['pickupLocation']?['name'] ?? '—'} → ${trip['dropoffLocation']?['name'] ?? '—'}',
            style: _T.subhead,
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Row(children: [
              _StatusPill(status: status),
              const SizedBox(width: 8),
              Text(
                  '₱${(trip['totalFare'] as num?)?.toStringAsFixed(2) ?? '0.00'}',
                  style: _T.body.copyWith(fontSize: 12)),
            ]),
          ),
          children: [
            Container(height: 1, color: _T.border),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _InfoRow('Trip ID', tripId),
                  _InfoRow('Distance',
                      '${(trip['distance'] as num?)?.toStringAsFixed(2) ?? '—'} km'),
                  _InfoRow(
                      'Duration', '${trip['estimatedDuration'] ?? '—'} mins'),
                  if (trip['userId'] != null) _InfoRow('User', trip['userId']),
                  if (trip['driverId'] != null)
                    _InfoRow('Driver', trip['driverId']),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Support Ticket Card ──────────────────────────────────────────────────────

class _SupportTicketCard extends StatelessWidget {
  final String ticketId;
  final Map<String, dynamic> ticket;
  final VoidCallback? onResolve;
  const _SupportTicketCard(
      {required this.ticketId, required this.ticket, this.onResolve});

  Color get _catColor {
    switch (ticket['category']) {
      case 'trip':
        return _T.blue;
      case 'payment':
        return _T.green;
      case 'account':
        return _T.amber;
      case 'driver':
        return _T.red;
      case 'app':
        return _T.slate;
      default:
        return _T.textTertiary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDriver = ticket['userType'] == 'driver';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _T.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _T.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            _InitialsAvatar(name: ticket['userName'] ?? 'U', color: _catColor),
            const SizedBox(width: 10),
            Expanded(
                child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ticket['userName'] ?? 'Unknown', style: _T.subhead),
                Text(ticket['userEmail'] ?? '',
                    style: _T.body.copyWith(fontSize: 11)),
              ],
            )),
            _Chip(
              label: isDriver ? 'Driver' : 'Commuter',
              color: isDriver ? _T.red : _T.blue,
            ),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            _Chip(
                label: (ticket['category'] as String? ?? 'other').toUpperCase(),
                color: _catColor),
          ]),
          const SizedBox(height: 10),
          Text(ticket['message'] ?? '', style: _T.body),
          if (onResolve != null) ...[
            const SizedBox(height: 14),
            _GhostBtn(
                label: 'Mark as Resolved',
                color: _T.green,
                onTap: onResolve!,
                fullWidth: true),
          ],
        ],
      ),
    );
  }
}

// ─── Verification Card ────────────────────────────────────────────────────────

class _VerificationCard extends StatelessWidget {
  final String userId;
  final Map<String, dynamic> user;
  final String status;
  final Future<void> Function(String, bool) onVerify;
  final void Function(BuildContext, String) onShowImage;
  const _VerificationCard({
    required this.userId,
    required this.user,
    required this.status,
    required this.onVerify,
    required this.onShowImage,
  });

  @override
  Widget build(BuildContext context) {
    final idUrl = user['idImageUrl'] as String?;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _T.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _T.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            _InitialsAvatar(name: user['fullName'] ?? 'U', color: _T.blue),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user['fullName'] ?? 'Unknown', style: _T.subhead),
                Text(user['email'] ?? '',
                    style: _T.body.copyWith(fontSize: 12)),
              ],
            )),
            _Chip(
                label: user['userType']?.toString() ?? 'regular',
                color: _T.slate),
          ]),
          const SizedBox(height: 14),
          if (idUrl != null)
            GestureDetector(
              onTap: () => onShowImage(context, idUrl),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  idUrl,
                  height: 150,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  loadingBuilder: (ctx, child, progress) {
                    if (progress == null) return child;
                    return Container(
                        height: 150,
                        color: _T.canvas,
                        child:
                            const Center(child: CircularProgressIndicator()));
                  },
                  errorBuilder: (ctx, e, s) => Container(
                      height: 150,
                      color: _T.canvas,
                      child: const Center(
                          child: Icon(Icons.broken_image,
                              color: _T.textTertiary))),
                ),
              ),
            )
          else
            Container(
                height: 72,
                decoration: BoxDecoration(
                    color: _T.canvas, borderRadius: BorderRadius.circular(8)),
                child: const Center(
                    child: Text('No ID uploaded',
                        style:
                            TextStyle(fontSize: 13, color: _T.textSecondary)))),
          if (status == 'pending') ...[
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                  child: _GhostBtn(
                      label: 'Approve',
                      color: _T.green,
                      onTap: () => onVerify(userId, true))),
              const SizedBox(width: 10),
              Expanded(
                  child: _GhostBtn(
                      label: 'Reject',
                      color: _T.red,
                      onTap: () => onVerify(userId, false))),
            ]),
          ],
          if (status == 'rejected') ...[
            const SizedBox(height: 12),
            _GhostBtn(
                label: 'Approve Anyway',
                color: _T.green,
                onTap: () => onVerify(userId, true),
                fullWidth: true),
          ],
        ],
      ),
    );
  }
}

// ─── Settings Form ────────────────────────────────────────────────────────────

class _SettingsForm extends StatefulWidget {
  final double initialBaseFare, initialPerKmRate;
  final Map<String, dynamic>? discounts;
  const _SettingsForm(
      {required this.initialBaseFare,
      required this.initialPerKmRate,
      this.discounts});

  @override
  State<_SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends State<_SettingsForm> {
  late TextEditingController _base, _perKm;
  bool _saving = false, _initialized = false;

  @override
  void initState() {
    super.initState();
    _base = TextEditingController();
    _perKm = TextEditingController();
  }

  @override
  void didUpdateWidget(_SettingsForm old) {
    super.didUpdateWidget(old);
    if (!_initialized && widget.initialBaseFare > 0) {
      _base.text = widget.initialBaseFare.toStringAsFixed(2);
      _perKm.text = widget.initialPerKmRate.toStringAsFixed(2);
      _initialized = true;
    }
  }

  @override
  void dispose() {
    _base.dispose();
    _perKm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final baseFare = double.tryParse(_base.text);
    final perKmRate = double.tryParse(_perKm.text);
    if (baseFare == null || perKmRate == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Enter valid numbers'),
          backgroundColor: _T.red,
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
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Fare rates updated'),
            backgroundColor: _T.green,
            behavior: SnackBarBehavior.floating));
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Error: $e'),
            backgroundColor: _T.red,
            behavior: SnackBarBehavior.floating));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final discounts = widget.discounts;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader('Fare Configuration'),
          const SizedBox(height: 14),
          _Surface(
              child: Column(
            children: [
              _FareInputRow(
                  label: 'Base Fare', controller: _base, showDivider: true),
              _FareInputRow(
                  label: 'Per KM Rate', controller: _perKm, showDivider: false),
            ],
          )),
          const SizedBox(height: 14),
          _saving
              ? const Center(
                  child: Padding(
                      padding: EdgeInsets.all(14),
                      child: CircularProgressIndicator()))
              : _PrimaryBtn(label: 'Save Fare Rates', onTap: _save),
          const SizedBox(height: 28),
          _SectionHeader('Discount Rates'),
          const SizedBox(height: 14),
          _Surface(
              child: Column(
            children: [
              _DiscountRow(
                  label: 'Student',
                  value: '${((discounts?['student'] ?? 0.20) * 100).toInt()}%',
                  showDivider: true),
              _DiscountRow(
                  label: 'PWD',
                  value: '${((discounts?['pwd'] ?? 0.20) * 100).toInt()}%',
                  showDivider: true),
              _DiscountRow(
                  label: 'Senior',
                  value: '${((discounts?['senior'] ?? 0.20) * 100).toInt()}%',
                  showDivider: false),
            ],
          )),
        ],
      ),
    );
  }
}

class _FareInputRow extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final bool showDivider;
  const _FareInputRow(
      {required this.label,
      required this.controller,
      required this.showDivider});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Row(children: [
          Expanded(child: Text(label, style: _T.subhead)),
          SizedBox(
            width: 120,
            child: TextField(
              controller: controller,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              textAlign: TextAlign.right,
              style: _T.heading.copyWith(fontSize: 14),
              decoration: InputDecoration(
                prefixText: '₱ ',
                prefixStyle: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: _T.textSecondary),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 13),
              ),
            ),
          ),
        ]),
      ),
      if (showDivider) Container(height: 1, color: _T.border),
    ]);
  }
}

class _DiscountRow extends StatelessWidget {
  final String label, value;
  final bool showDivider;
  const _DiscountRow(
      {required this.label, required this.value, required this.showDivider});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: _T.subhead),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _T.green.withOpacity(0.08),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: _T.green.withOpacity(0.2)),
              ),
              child: Text(value,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _T.green)),
            ),
          ],
        ),
      ),
      if (showDivider) Container(height: 1, color: _T.border),
    ]);
  }
}

// ─── Shared Primitive Widgets ─────────────────────────────────────────────────

class _TabBar extends StatelessWidget {
  final List<String> tabs;
  const _TabBar({required this.tabs});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _T.surface,
      child: TabBar(
        labelColor: _T.red,
        unselectedLabelColor: _T.textSecondary,
        indicatorColor: _T.red,
        indicatorWeight: 2,
        labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        unselectedLabelStyle:
            const TextStyle(fontSize: 13, fontWeight: FontWeight.w400),
        tabs: tabs.map((t) => Tab(text: t)).toList(),
      ),
    );
  }
}

class _Surface extends StatelessWidget {
  final Widget child;
  const _Surface({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _T.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _T.border),
      ),
      child: child,
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String text;
  const _SectionHeader(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(text, style: _T.heading.copyWith(fontSize: 14));
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(text,
        style: _T.label.copyWith(fontSize: 12, color: _T.textSecondary));
  }
}

class _CleanField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final int maxLines;
  const _CleanField(
      {required this.controller, required this.hint, this.maxLines = 1});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: _T.subhead,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(fontSize: 13, color: _T.textTertiary),
        filled: true,
        fillColor: _T.canvas,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: _T.border)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: _T.border)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: _T.red, width: 1.5)),
      ),
    );
  }
}

class _PrimaryBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _PrimaryBtn({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
            color: _T.red, borderRadius: BorderRadius.circular(9)),
        alignment: Alignment.center,
        child: Text(label,
            style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Colors.white)),
      ),
    );
  }
}

class _GhostBtn extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool fullWidth;
  const _GhostBtn(
      {required this.label,
      required this.color,
      required this.onTap,
      this.fullWidth = false});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: fullWidth ? double.infinity : null,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.06),
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: color.withOpacity(0.25)),
        ),
        alignment: Alignment.center,
        child: Text(label,
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w700, color: color)),
      ),
    );
  }
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _IconBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
            color: _T.canvas, borderRadius: BorderRadius.circular(7)),
        child: Icon(icon, size: 15, color: _T.textSecondary),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final Color color;
  const _Chip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: color.withOpacity(0.18)),
      ),
      child: Text(label.toUpperCase(),
          style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: color,
              letterSpacing: 0.5)),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String status;
  const _StatusPill({required this.status});

  Color get _color {
    switch (status) {
      case 'completed':
        return _T.green;
      case 'in_progress':
        return _T.blue;
      case 'accepted':
        return _T.amber;
      case 'cancelled':
        return _T.red;
      case 'verified':
        return _T.green;
      case 'rejected':
        return _T.red;
      case 'pending':
        return _T.amber;
      default:
        return _T.textTertiary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: _color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(status,
          style: TextStyle(
              fontSize: 11, fontWeight: FontWeight.w600, color: _color)),
    );
  }
}

class _TripDot extends StatelessWidget {
  final String status;
  const _TripDot({required this.status});

  Color get _color {
    switch (status) {
      case 'completed':
        return _T.green;
      case 'in_progress':
        return _T.blue;
      case 'accepted':
        return _T.amber;
      case 'cancelled':
        return _T.red;
      default:
        return _T.textTertiary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 9,
      height: 9,
      margin: const EdgeInsets.only(top: 2),
      decoration: BoxDecoration(color: _color, shape: BoxShape.circle),
    );
  }
}

class _VerIcon extends StatelessWidget {
  final String status;
  const _VerIcon({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    IconData icon;
    switch (status) {
      case 'verified':
        color = _T.green;
        icon = Icons.verified_outlined;
        break;
      case 'rejected':
        color = _T.red;
        icon = Icons.cancel_outlined;
        break;
      case 'pending':
        color = _T.amber;
        icon = Icons.hourglass_empty;
        break;
      default:
        color = _T.textTertiary;
        icon = Icons.remove;
    }
    return Icon(icon, size: 17, color: color);
  }
}

class _InitialsAvatar extends StatelessWidget {
  final String name;
  final Color color;
  const _InitialsAvatar({required this.name, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(9),
      ),
      alignment: Alignment.center,
      child: Text(name[0].toUpperCase(),
          style: TextStyle(
              fontSize: 14, fontWeight: FontWeight.w800, color: color)),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label, value;
  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [
        SizedBox(
            width: 80,
            child: Text(label, style: _T.label.copyWith(fontSize: 11))),
        Expanded(child: Text(value, style: _T.mono)),
      ]),
    );
  }
}

class _Loader extends StatelessWidget {
  const _Loader();

  @override
  Widget build(BuildContext context) {
    return const Center(
        child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2, color: _T.red)));
  }
}

Widget _EmptyState(String msg, {bool isError = false}) {
  return Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(isError ? Icons.error_outline : Icons.inbox_outlined,
            size: 28, color: isError ? _T.red : _T.textTertiary),
        const SizedBox(height: 8),
        Text(msg,
            style: TextStyle(
                fontSize: 13, color: isError ? _T.red : _T.textSecondary)),
      ],
    ),
  );
}

// ─── Nav Item ─────────────────────────────────────────────────────────────────

class _NavItem {
  final IconData icon;
  final String label;
  const _NavItem({required this.icon, required this.label});
}
