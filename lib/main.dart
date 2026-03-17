import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';
import 'screens/splash_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/login_splash_screens.dart';
import 'utils/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const TaraTrikeApp());
}

class TaraTrikeApp extends StatelessWidget {
  const TaraTrikeApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TaraTrike',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SplashScreen();
        }
        if (snapshot.data == null) {
          return const LoginScreen();
        }
        return _RoleLoader(uid: snapshot.data!.uid);
      },
    );
  }
}

class _RoleLoader extends StatefulWidget {
  final String uid;
  _RoleLoader({required this.uid}) : super(key: ValueKey<String>(uid));

  @override
  State<_RoleLoader> createState() => _RoleLoaderState();
}

class _RoleLoaderState extends State<_RoleLoader> {
  late Future<_AuthResult> _authFuture;

  @override
  void initState() {
    super.initState();
    _authFuture = _checkAuth(widget.uid);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_AuthResult>(
      future: _authFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SplashScreen();
        }

        final result = snapshot.data;
        if (result == null || result.role == 'unknown') {
          return const SplashScreen();
        }

        // ── Banned user — sign out and show error ──
        if (result.isBanned) {
          WidgetsBinding.instance.addPostFrameCallback((_) async {
            await FirebaseAuth.instance.signOut();
            if (context.mounted) {
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (_) => AlertDialog(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  title: const Text('Account Banned',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.error)),
                  content: const Text(
                      'Your account has been banned. Please contact support for assistance.',
                      style:
                          TextStyle(fontSize: 13, color: AppColors.mediumGray)),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const AuthGate()),
                        (route) => false,
                      ),
                      child: const Text('OK',
                          style: TextStyle(
                              color: AppColors.error,
                              fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              );
            }
          });
          return const SplashScreen();
        }

        switch (result.role) {
          case 'commuter':
            return const CommuterLoginSplash();
          case 'driver':
            return const DriverLoginSplash();
          case 'admin':
            return const AdminLoginSplash();
          default:
            return const SplashScreen();
        }
      },
    );
  }

  Future<_AuthResult> _checkAuth(String uid) async {
    try {
      for (int i = 0; i < 5; i++) {
        // Check users
        final userDoc =
            await FirebaseFirestore.instance.collection('users').doc(uid).get();
        if (userDoc.exists) {
          final isBanned = (userDoc.data())?['isBanned'] ?? false;
          return _AuthResult(role: 'commuter', isBanned: isBanned);
        }

        // Check drivers
        final driverDoc = await FirebaseFirestore.instance
            .collection('drivers')
            .doc(uid)
            .get();
        if (driverDoc.exists) {
          final isBanned = (driverDoc.data())?['isBanned'] ?? false;
          return _AuthResult(role: 'driver', isBanned: isBanned);
        }

        // Check admins
        final adminDoc = await FirebaseFirestore.instance
            .collection('admins')
            .doc(uid)
            .get();
        if (adminDoc.exists) {
          return _AuthResult(role: 'admin', isBanned: false);
        }

        if (i < 4) await Future.delayed(const Duration(milliseconds: 500));
      }
      return _AuthResult(role: 'unknown', isBanned: false);
    } catch (e) {
      print('Error checking auth: $e');
      return _AuthResult(role: 'unknown', isBanned: false);
    }
  }
}

class _AuthResult {
  final String role;
  final bool isBanned;
  const _AuthResult({required this.role, required this.isBanned});
}
