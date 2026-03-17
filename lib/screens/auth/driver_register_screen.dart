import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/app_theme.dart';
import '../driver/driver_dashboard.dart';

class DriverRegisterScreen extends StatefulWidget {
  const DriverRegisterScreen({Key? key}) : super(key: key);

  @override
  State<DriverRegisterScreen> createState() => _DriverRegisterScreenState();
}

class _DriverRegisterScreenState extends State<DriverRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _licenseController = TextEditingController();
  final _plateController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _licenseController.dispose();
    _plateController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      await FirebaseFirestore.instance.collection('drivers').doc(credential.user!.uid).set({
        'fullName': _fullNameController.text.trim(),
        'email': _emailController.text.trim(),
        'phoneNumber': _phoneController.text.trim(),
        'licenseNumber': _licenseController.text.trim(),
        'plateNumber': _plateController.text.trim(),
        'isAvailable': false,
        'isActive': true,
        'isApproved': false,
        'rating': 5.0,
        'totalTrips': 0,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const DriverDashboard()),
          (route) => false,
        );
      }
    } on FirebaseAuthException catch (e) {
      String message = 'An error occurred';
      if (e.code == 'weak-password') message = 'The password is too weak';
      else if (e.code == 'email-already-in-use') message = 'An account already exists for this email';
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: AppColors.error, behavior: SnackBarBehavior.floating));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error, behavior: SnackBarBehavior.floating));
    } finally {
      if (mounted) setState(() => _isLoading = false);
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
        title: const Text('Driver Registration', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.darkGray)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [

                // ── Header ────────────────────────────────────────────
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryRed.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.secondaryRed.withOpacity(0.15)),
                  ),
                  child: Row(children: [
                    Container(
                      width: 44, height: 44,
                      decoration: BoxDecoration(color: AppColors.secondaryRed.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                      alignment: Alignment.center,
                      child: const Icon(Icons.two_wheeler_rounded, size: 22, color: AppColors.secondaryRed),
                    ),
                    const SizedBox(width: 14),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('DRIVER REGISTRATION', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.secondaryRed, letterSpacing: 0.3)),
                      const SizedBox(height: 2),
                      Text('Mag rehistro na at pumasada!', style: TextStyle(fontSize: 12, color: AppColors.secondaryRed.withOpacity(0.6))),
                    ])),
                  ]),
                ),

                const SizedBox(height: 24),

                // ── Personal Info ────────────────────────────────────
                _sectionLabel('PERSONAL INFORMATION'),
                const SizedBox(height: 10),

                _fieldLabel('Buong Pangalan'),
                const SizedBox(height: 6),
                _textField(controller: _fullNameController, hint: 'Juan dela Cruz', icon: Icons.person_outline,
                  validator: (v) => (v == null || v.isEmpty) ? 'Please enter your full name' : null),

                const SizedBox(height: 14),

                _fieldLabel('Email'),
                const SizedBox(height: 6),
                _textField(controller: _emailController, hint: 'you@example.com', icon: Icons.email_outlined, keyboardType: TextInputType.emailAddress,
                  validator: (v) { if (v == null || v.isEmpty) return 'Please enter your email'; if (!v.contains('@')) return 'Please enter a valid email'; return null; }),

                const SizedBox(height: 14),

                _fieldLabel('Phone Number'),
                const SizedBox(height: 6),
                _textField(controller: _phoneController, hint: '+639171234567', icon: Icons.phone_outlined, keyboardType: TextInputType.phone,
                  validator: (v) => (v == null || v.isEmpty) ? 'Please enter your phone number' : null),

                const SizedBox(height: 14),

                _fieldLabel('Password'),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  style: const TextStyle(fontSize: 14, color: AppColors.darkGray),
                  decoration: InputDecoration(
                    hintText: '••••••••',
                    hintStyle: const TextStyle(fontSize: 14, color: AppColors.mediumGray),
                    prefixIcon: const Icon(Icons.lock_outline, size: 18, color: AppColors.mediumGray),
                    suffixIcon: GestureDetector(
                      onTap: () => setState(() => _obscurePassword = !_obscurePassword),
                      child: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 18, color: AppColors.mediumGray),
                    ),
                    filled: true, fillColor: AppColors.white,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.black.withOpacity(0.1))),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.black.withOpacity(0.1))),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.secondaryRed)),
                    errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.error)),
                    focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.error)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  ),
                  validator: (v) { if (v == null || v.isEmpty) return 'Please enter a password'; if (v.length < 6) return 'Password must be at least 6 characters'; return null; },
                ),

                const SizedBox(height: 24),

                // ── Vehicle Info ─────────────────────────────────────
                _sectionLabel('VEHICLE INFORMATION'),
                const SizedBox(height: 10),

                _fieldLabel("Driver's License Number"),
                const SizedBox(height: 6),
                _textField(controller: _licenseController, hint: 'e.g. N01-23-456789', icon: Icons.badge_outlined,
                  validator: (v) => (v == null || v.isEmpty) ? "Please enter your driver's license number" : null),

                const SizedBox(height: 14),

                _fieldLabel('Tricycle Plate Number'),
                const SizedBox(height: 6),
                _textField(controller: _plateController, hint: 'e.g. ABC 1234', icon: Icons.confirmation_number_outlined,
                  validator: (v) => (v == null || v.isEmpty) ? 'Please enter your plate number' : null),

                const SizedBox(height: 14),

                // Info notice
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.primaryBlue.withOpacity(0.2)),
                  ),
                  child: const Row(children: [
                    Icon(Icons.info_outline, color: AppColors.primaryBlue, size: 15),
                    SizedBox(width: 10),
                    Expanded(child: Text('Your account will be reviewed by admin before you can accept trips.', style: TextStyle(fontSize: 12, color: AppColors.primaryBlue, fontWeight: FontWeight.w500))),
                  ]),
                ),

                const SizedBox(height: 28),

                // ── Register button ──────────────────────────────────
                GestureDetector(
                  onTap: _isLoading ? null : _register,
                  child: Container(
                    height: 52,
                    decoration: BoxDecoration(
                      color: _isLoading ? AppColors.secondaryRed.withOpacity(0.5) : AppColors.secondaryRed,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: _isLoading
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, valueColor: AlwaysStoppedAnimation<Color>(AppColors.white)))
                        : const Text('REGISTER AS DRIVER', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.white, letterSpacing: 0.3)),
                  ),
                ),

                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 14, color: AppColors.mediumGray),
      prefixIcon: Icon(icon, size: 18, color: AppColors.mediumGray),
      filled: true, fillColor: AppColors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.black.withOpacity(0.1))),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.black.withOpacity(0.1))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.secondaryRed)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.error)),
      focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.error)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    );
  }

  Widget _textField({required TextEditingController controller, required String hint, required IconData icon, TextInputType? keyboardType, String? Function(String?)? validator}) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      style: const TextStyle(fontSize: 14, color: AppColors.darkGray),
      decoration: _inputDecoration(hint, icon),
      validator: validator,
    );
  }

  Widget _sectionLabel(String text) {
    return Text(text, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.mediumGray, letterSpacing: 0.7));
  }

  Widget _fieldLabel(String text) {
    return Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.darkGray, letterSpacing: 0.3));
  }
}