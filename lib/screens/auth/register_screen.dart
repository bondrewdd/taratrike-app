import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import '../../utils/app_theme.dart';
import 'set_pickup_location_screen.dart';

const String _cloudinaryCloudName = 'dplkubdhr';
const String _cloudinaryUploadPreset = 'taratrike_ids';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({Key? key}) : super(key: key);

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  String? _selectedUserType;
  File? _idImageFile;
  bool _isLoading = false;
  bool _isUploadingImage = false;

  final List<Map<String, dynamic>> _userTypes = [
    {'type': 'student', 'label': 'Student', 'discount': '20% Discount', 'idHint': 'School ID / Enrollment Form'},
    {'type': 'pwd', 'label': 'PWD', 'discount': '20% Discount', 'idHint': 'PWD ID Card'},
    {'type': 'senior', 'label': 'Senior Citizen', 'discount': '20% Discount', 'idHint': 'Senior Citizen ID'},
    {'type': 'regular', 'label': 'Regular', 'discount': 'Standard Fare', 'idHint': null},
  ];

  bool get _requiresId => _selectedUserType != null && _selectedUserType != 'regular';

  String get _idHint {
    final match = _userTypes.firstWhere((t) => t['type'] == _selectedUserType, orElse: () => {'idHint': 'Valid ID'});
    return match['idHint'] ?? 'Valid ID';
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source, imageQuality: 80, maxWidth: 1200);
    if (picked != null) setState(() => _idImageFile = File(picked.path));
  }

  void _showImageSourceSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 36, height: 4, margin: const EdgeInsets.only(bottom: 20), decoration: BoxDecoration(color: Colors.black.withOpacity(0.12), borderRadius: BorderRadius.circular(2))),
          const Text('Upload ID Photo', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.darkGray)),
          const SizedBox(height: 16),
          _sheetTile(Icons.camera_alt_outlined, 'Take a Photo', () { Navigator.pop(context); _pickImage(ImageSource.camera); }),
          const SizedBox(height: 10),
          _sheetTile(Icons.photo_library_outlined, 'Choose from Gallery', () { Navigator.pop(context); _pickImage(ImageSource.gallery); }),
        ]),
      ),
    );
  }

  Widget _sheetTile(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(color: const Color(0xFFF3F3F3), borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          Icon(icon, size: 20, color: AppColors.darkGray),
          const SizedBox(width: 12),
          Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.darkGray)),
        ]),
      ),
    );
  }

  Future<String?> _uploadIdImage(String uid) async {
    if (_idImageFile == null) return null;
    setState(() => _isUploadingImage = true);
    try {
      final uri = Uri.parse('https://api.cloudinary.com/v1_1/$_cloudinaryCloudName/image/upload');
      final request = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = _cloudinaryUploadPreset
        ..fields['folder'] = 'id_verifications'
        ..fields['context'] = 'uid=$uid'
        ..files.add(await http.MultipartFile.fromPath('file', _idImageFile!.path));
      final response = await request.send();
      final responseBody = await response.stream.bytesToString();
      if (response.statusCode == 200) {
        return jsonDecode(responseBody)['secure_url'] as String?;
      } else {
        throw Exception('Cloudinary error: $responseBody');
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to upload ID: $e'), backgroundColor: AppColors.error, behavior: SnackBarBehavior.floating));
      return null;
    } finally {
      if (mounted) setState(() => _isUploadingImage = false);
    }
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedUserType == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select your user type'), backgroundColor: AppColors.error, behavior: SnackBarBehavior.floating));
      return;
    }
    if (_requiresId && _idImageFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please upload your ID for verification'), backgroundColor: AppColors.error, behavior: SnackBarBehavior.floating));
      return;
    }
    setState(() => _isLoading = true);
    try {
      final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      final uid = credential.user!.uid;
      String? idImageUrl;
      if (_requiresId) {
        idImageUrl = await _uploadIdImage(uid);
        if (idImageUrl == null) { await credential.user!.delete(); setState(() => _isLoading = false); return; }
      }
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'fullName': _fullNameController.text.trim(),
        'email': _emailController.text.trim(),
        'phoneNumber': _phoneController.text.trim(),
        'userType': _selectedUserType,
        'discountRate': _selectedUserType == 'regular' ? 0.0 : 0.20,
        'fixedPickupLocation': null,
        'isActive': true,
        'idImageUrl': idImageUrl,
        'idVerificationStatus': _requiresId ? 'pending' : 'not_required',
        'idVerifiedAt': null,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        if (_requiresId) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Account created! Your ID is pending admin verification.'), backgroundColor: AppColors.success, duration: Duration(seconds: 3), behavior: SnackBarBehavior.floating));
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const SetPickupLocationScreen()));
      }
    } on FirebaseAuthException catch (e) {
      String message = 'An error occurred';
      if (e.code == 'weak-password') message = 'The password is too weak';
      else if (e.code == 'email-already-in-use') message = 'An account already exists for this email';
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: AppColors.error, behavior: SnackBarBehavior.floating));
    } catch (e) {
      await FirebaseAuth.instance.signOut();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Registration failed: $e'), backgroundColor: AppColors.error, behavior: SnackBarBehavior.floating));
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
        title: const Text('Mag Rehistro', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.darkGray)),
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
                    color: AppColors.primaryBlue.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.primaryBlue.withOpacity(0.15)),
                  ),
                  child: Row(children: [
                    Container(
                      width: 44, height: 44,
                      decoration: BoxDecoration(color: AppColors.primaryBlue.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                      alignment: Alignment.center,
                      child: const Icon(Icons.person_outline_rounded, size: 22, color: AppColors.primaryBlue),
                    ),
                    const SizedBox(width: 14),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('PASAHERO REGISTRATION', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primaryBlue, letterSpacing: 0.3)),
                      const SizedBox(height: 2),
                      Text('Gumawa ng account para sumakay', style: TextStyle(fontSize: 12, color: AppColors.primaryBlue.withOpacity(0.6))),
                    ])),
                  ]),
                ),

                const SizedBox(height: 24),

                // ── User Type ────────────────────────────────────────
                _sectionLabel('USER TYPE'),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: _selectedUserType,
                  isExpanded: true,
                  decoration: _inputDecoration('Pumili ng user type', Icons.badge_outlined),
                  items: _userTypes.map((type) => DropdownMenuItem<String>(
                    value: type['type'] as String,
                    child: Text('${type['label']}  ·  ${type['discount']}', style: const TextStyle(fontSize: 14)),
                  )).toList(),
                  onChanged: (value) => setState(() { _selectedUserType = value; if (value == 'regular') _idImageFile = null; }),
                  validator: (value) => value == null ? 'Please select your user type' : null,
                ),

                // ── ID Upload ────────────────────────────────────────
                if (_requiresId) ...[
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withOpacity(0.06),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.warning.withOpacity(0.3)),
                    ),
                    child: Row(children: [
                      const Icon(Icons.info_outline, color: AppColors.warning, size: 16),
                      const SizedBox(width: 10),
                      Expanded(child: Text(
                        'Upload a clear photo of your $_idHint for verification.',
                        style: const TextStyle(fontSize: 12, color: AppColors.warning, fontWeight: FontWeight.w500),
                      )),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: _showImageSourceSheet,
                    child: Container(
                      height: 160,
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _idImageFile != null ? AppColors.success : Colors.black.withOpacity(0.1), width: _idImageFile != null ? 1.8 : 1),
                      ),
                      child: _idImageFile != null
                          ? Stack(fit: StackFit.expand, children: [
                              ClipRRect(borderRadius: BorderRadius.circular(11), child: Image.file(_idImageFile!, fit: BoxFit.cover)),
                              Positioned(top: 8, right: 8,
                                child: GestureDetector(
                                  onTap: () => setState(() => _idImageFile = null),
                                  child: Container(padding: const EdgeInsets.all(4), decoration: const BoxDecoration(color: AppColors.error, shape: BoxShape.circle), child: const Icon(Icons.close, color: AppColors.white, size: 14)),
                                ),
                              ),
                              Positioned(bottom: 8, right: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(color: AppColors.success, borderRadius: BorderRadius.circular(20)),
                                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                                    Icon(Icons.check, color: AppColors.white, size: 12),
                                    SizedBox(width: 4),
                                    Text('ID Uploaded', style: TextStyle(color: AppColors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                                  ]),
                                ),
                              ),
                            ])
                          : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                              Icon(Icons.upload_file_outlined, size: 36, color: AppColors.mediumGray.withOpacity(0.5)),
                              const SizedBox(height: 10),
                              Text('Tap to upload $_idHint', style: const TextStyle(fontSize: 13, color: AppColors.mediumGray)),
                              const SizedBox(height: 4),
                              const Text('Camera or Gallery', style: TextStyle(fontSize: 11, color: AppColors.mediumGray)),
                            ]),
                    ),
                  ),
                ],

                const SizedBox(height: 24),

                // ── Personal Info ────────────────────────────────────
                _sectionLabel('PERSONAL NA IMPORMASYON'),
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
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primaryBlue)),
                    errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.error)),
                    focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.error)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  ),
                  validator: (v) { if (v == null || v.isEmpty) return 'Please enter a password'; if (v.length < 6) return 'Password must be at least 6 characters'; return null; },
                ),

                const SizedBox(height: 28),

                // ── Register button ──────────────────────────────────
                GestureDetector(
                  onTap: (_isLoading || _isUploadingImage) ? null : _register,
                  child: Container(
                    height: 52,
                    decoration: BoxDecoration(
                      color: (_isLoading || _isUploadingImage) ? AppColors.primaryBlue.withOpacity(0.5) : AppColors.primaryBlue,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: (_isLoading || _isUploadingImage)
                        ? Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                            const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, valueColor: AlwaysStoppedAnimation<Color>(AppColors.white))),
                            const SizedBox(width: 10),
                            Text(_isUploadingImage ? 'Uploading ID...' : 'Creating account...', style: const TextStyle(fontSize: 13, color: AppColors.white)),
                          ])
                        : const Text('CONTINUE TO SET PICKUP LOCATION', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.white, letterSpacing: 0.3)),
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
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primaryBlue)),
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