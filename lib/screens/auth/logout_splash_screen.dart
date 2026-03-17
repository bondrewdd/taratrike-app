import 'package:flutter/material.dart';
import '../../utils/app_theme.dart';
import '../../main.dart';

class LogoutSplashScreen extends StatefulWidget {
  const LogoutSplashScreen({Key? key}) : super(key: key);

  @override
  State<LogoutSplashScreen> createState() => _LogoutSplashScreenState();
}

class _LogoutSplashScreenState extends State<LogoutSplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnim;
  late Animation<double> _scaleAnim;
  late Animation<double> _checkAnim;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _fadeAnim = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.4, curve: Curves.easeIn),
    );

    _scaleAnim = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.4, curve: Curves.elasticOut),
      ),
    );

    _checkAnim = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.4, 0.75, curve: Curves.easeOut),
    );

    _controller.forward();

    Future.delayed(const Duration(milliseconds: 2400), () {
      if (mounted) {
        // ── Go back to AuthGate so it can detect the new login ──
        Navigator.of(context).pushAndRemoveUntil(
          PageRouteBuilder(
            pageBuilder: (_, __, ___) => const AuthGate(),
            transitionsBuilder: (_, animation, __, child) => FadeTransition(
              opacity: animation,
              child: child,
            ),
            transitionDuration: const Duration(milliseconds: 500),
          ),
          (route) => false,
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return FadeTransition(
              opacity: _fadeAnim,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ScaleTransition(
                    scale: _scaleAnim,
                    child: Text(
                      'TaraTrike',
                      style: AppTheme.brandingFont(fontSize: 42, color: AppColors.secondaryRed),
                    ),
                  ),
                  const SizedBox(height: 32),
                  ScaleTransition(
                    scale: _checkAnim,
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: AppColors.success.withOpacity(0.1),
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.success, width: 2),
                      ),
                      child: const Icon(Icons.check_rounded, color: AppColors.success, size: 40),
                    ),
                  ),
                  const SizedBox(height: 20),
                  FadeTransition(
                    opacity: _checkAnim,
                    child: const Text(
                      'Logged out successfully',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: AppColors.darkGray),
                    ),
                  ),
                  const SizedBox(height: 8),
                  FadeTransition(
                    opacity: _checkAnim,
                    child: const Text(
                      'See you next time!',
                      style: TextStyle(fontSize: 13, color: AppColors.mediumGray),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}