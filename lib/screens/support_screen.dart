import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/app_theme.dart';

class SupportScreen extends StatefulWidget {
  final String userType; // 'commuter' or 'driver'

  const SupportScreen({Key? key, required this.userType}) : super(key: key);

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  final _messageController = TextEditingController();
  String? _selectedCategory;
  bool _sending = false;
  bool _sent = false;

  final List<_Category> _categories = const [
    _Category(id: 'trip', label: 'Trip Issue', icon: Icons.route_outlined),
    _Category(id: 'payment', label: 'Payment', icon: Icons.payments_outlined),
    _Category(id: 'account', label: 'Account', icon: Icons.person_outline),
    _Category(id: 'driver', label: 'Driver Concern', icon: Icons.local_taxi_outlined),
    _Category(id: 'app', label: 'App Problem', icon: Icons.bug_report_outlined),
    _Category(id: 'other', label: 'Other', icon: Icons.help_outline),
  ];

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Please select a category'),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }
    if (_messageController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Please enter your message'),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }

    setState(() => _sending = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('Not logged in');

      // Fetch sender name
      final collection = widget.userType == 'driver' ? 'drivers' : 'users';
      final doc = await FirebaseFirestore.instance.collection(collection).doc(user.uid).get();
      final name = (doc.data())?['fullName'] ?? 'Unknown';

      await FirebaseFirestore.instance.collection('support_tickets').add({
        'userId': user.uid,
        'userEmail': user.email ?? '',
        'userName': name,
        'userType': widget.userType,
        'category': _selectedCategory,
        'message': _messageController.text.trim(),
        'status': 'open',
        'createdAt': FieldValue.serverTimestamp(),
      });

      setState(() { _sending = false; _sent = true; });
    } catch (e) {
      if (mounted) {
        setState(() => _sending = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error sending: $e'),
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
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        scrolledUnderElevation: 1,
        shadowColor: Colors.black.withOpacity(0.06),
        iconTheme: const IconThemeData(color: AppColors.darkGray),
        title: const Text('Customer Support', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.darkGray)),
      ),
      body: _sent ? _buildSuccessView() : _buildFormView(),
    );
  }

  Widget _buildFormView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header info
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.primaryBlue.withOpacity(0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primaryBlue.withOpacity(0.2)),
            ),
            child: const Row(
              children: [
                Icon(Icons.support_agent_outlined, color: AppColors.primaryBlue, size: 16),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Ipadala ang iyong concern sa admin. Susubukan naming sumagot sa lalong madaling panahon.',
                    style: TextStyle(fontSize: 12, color: AppColors.primaryBlue, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Category
          const Text('KATEGORYA', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.mediumGray, letterSpacing: 0.7)),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.4,
            children: _categories.map((cat) {
              final selected = _selectedCategory == cat.id;
              return GestureDetector(
                onTap: () => setState(() => _selectedCategory = cat.id),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.secondaryRed.withOpacity(0.06) : AppColors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected ? AppColors.secondaryRed : Colors.black.withOpacity(0.07),
                      width: selected ? 1.8 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(cat.icon, size: 20, color: selected ? AppColors.secondaryRed : AppColors.mediumGray),
                      const SizedBox(height: 6),
                      Text(
                        cat.label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected ? AppColors.secondaryRed : AppColors.darkGray,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 24),

          // Message
          const Text('MENSAHE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.mediumGray, letterSpacing: 0.7)),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.black.withOpacity(0.08)),
            ),
            child: TextField(
              controller: _messageController,
              maxLines: 6,
              style: const TextStyle(fontSize: 14, color: AppColors.darkGray),
              decoration: const InputDecoration(
                hintText: 'Ilarawan ang iyong problema o tanong...',
                hintStyle: TextStyle(fontSize: 14, color: AppColors.mediumGray),
                border: InputBorder.none,
                contentPadding: EdgeInsets.all(16),
              ),
            ),
          ),

          const SizedBox(height: 28),

          // Send button
          GestureDetector(
            onTap: _sending ? null : _send,
            child: Container(
              height: 52,
              decoration: BoxDecoration(
                color: _sending ? AppColors.secondaryRed.withOpacity(0.5) : AppColors.secondaryRed,
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: _sending
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, valueColor: AlwaysStoppedAnimation<Color>(AppColors.white)))
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.send_outlined, size: 16, color: AppColors.white),
                        SizedBox(width: 8),
                        Text('Ipadala', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.white, letterSpacing: 0.3)),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(color: AppColors.success.withOpacity(0.1), shape: BoxShape.circle),
              alignment: Alignment.center,
              child: const Icon(Icons.mark_email_read_outlined, size: 40, color: AppColors.success),
            ),
            const SizedBox(height: 24),
            const Text('Natanggap na!', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.darkGray)),
            const SizedBox(height: 8),
            const Text('Ang iyong mensahe ay naipadala na sa admin. Salamat sa iyong pag-uulat.', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: AppColors.mediumGray)),
            const SizedBox(height: 36),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                decoration: BoxDecoration(color: AppColors.secondaryRed, borderRadius: BorderRadius.circular(12)),
                child: const Text('Bumalik', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Category {
  final String id;
  final String label;
  final IconData icon;
  const _Category({required this.id, required this.label, required this.icon});
}