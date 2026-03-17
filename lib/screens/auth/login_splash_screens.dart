import 'package:flutter/material.dart';
import '../../utils/app_theme.dart';
import '../commuter/commuter_home.dart';
import '../driver/driver_dashboard.dart';
import '../admin/admin_dashboard.dart';

// ─── Shared loading dots widget ───────────────────────────────────────────

class _LoadingDots extends StatefulWidget {
  final Color color;
  const _LoadingDots({required this.color});

  @override
  State<_LoadingDots> createState() => _LoadingDotsState();
}

class _LoadingDotsState extends State<_LoadingDots>
    with SingleTickerProviderStateMixin {
  late AnimationController _dotController;

  @override
  void initState() {
    super.initState();
    _dotController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _dotController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _dotController,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final delay = i / 3;
            double t = (_dotController.value - delay).clamp(0.0, 1.0);
            final opacity = (0.3 + 0.7 * (0.5 - (t - 0.5).abs() * 2).clamp(0.0, 1.0));
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: widget.color.withOpacity(opacity),
                shape: BoxShape.circle,
              ),
            );
          }),
        );
      },
    );
  }
}

// ─── Base splash state ────────────────────────────────────────────────────

abstract class _BaseLoginSplashState<T extends StatefulWidget>
    extends State<T> with SingleTickerProviderStateMixin {
  late AnimationController controller;
  late Animation<double> fadeAnim;
  late Animation<double> slideAnim;
  late Animation<double> iconAnim;
  late Animation<double> textAnim;

  Widget destination();
  Widget buildContent(BuildContext context);

  @override
  void initState() {
    super.initState();

    controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );

    fadeAnim = CurvedAnimation(
      parent: controller,
      curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
    );

    slideAnim = Tween<double>(begin: 40, end: 0).animate(
      CurvedAnimation(
        parent: controller,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
      ),
    );

    iconAnim = CurvedAnimation(
      parent: controller,
      curve: const Interval(0.3, 0.7, curve: Curves.elasticOut),
    );

    textAnim = CurvedAnimation(
      parent: controller,
      curve: const Interval(0.55, 0.85, curve: Curves.easeOut),
    );

    controller.forward();

    Future.delayed(const Duration(milliseconds: 2800), () {
      if (mounted) {
        // ── Use pushReplacement so AuthGate stays in the stack ──
        // This allows AuthGate's StreamBuilder to properly detect
        // auth state changes when the user logs out later.
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (_, __, ___) => destination(),
            transitionsBuilder: (_, animation, __, child) => FadeTransition(
              opacity: animation,
              child: child,
            ),
            transitionDuration: const Duration(milliseconds: 600),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: controller,
        builder: (context, _) => buildContent(context),
      ),
    );
  }

  Widget buildSplashBody({
    required List<Color> gradientColors,
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    Color? iconBorder,
    required String title,
    required String subtitle,
    required Color dotsColor,
  }) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: gradientColors,
        ),
      ),
      child: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ScaleTransition(
                scale: iconAnim,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: iconBg,
                    shape: BoxShape.circle,
                    border: iconBorder != null
                        ? Border.all(color: iconBorder, width: 2)
                        : null,
                  ),
                  child: Icon(icon, size: 54, color: iconColor),
                ),
              ),
              const SizedBox(height: 28),
              FadeTransition(
                opacity: fadeAnim,
                child: Transform.translate(
                  offset: Offset(0, slideAnim.value),
                  child: Text('TaraTrike', style: AppTheme.brandingFont(fontSize: 44, color: AppColors.white)),
                ),
              ),
              const SizedBox(height: 12),
              FadeTransition(
                opacity: textAnim,
                child: Column(children: [
                  Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.white)),
                  const SizedBox(height: 6),
                  Text(subtitle, style: TextStyle(fontSize: 14, color: AppColors.white.withOpacity(0.75))),
                ]),
              ),
              const SizedBox(height: 48),
              FadeTransition(opacity: textAnim, child: _LoadingDots(color: dotsColor)),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildSplashBodyWithImageIcon({
    required List<Color> gradientColors,
    required String imagePath,
    required Color iconBg,
    Color? iconBorder,
    required String title,
    required String subtitle,
    required Color dotsColor,
  }) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: gradientColors,
        ),
      ),
      child: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ScaleTransition(
                scale: iconAnim,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: iconBg,
                    shape: BoxShape.circle,
                    border: iconBorder != null
                        ? Border.all(color: iconBorder, width: 2)
                        : null,
                  ),
                  child: ClipOval(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Image.asset(imagePath, fit: BoxFit.contain),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              FadeTransition(
                opacity: fadeAnim,
                child: Transform.translate(
                  offset: Offset(0, slideAnim.value),
                  child: Text('TaraTrike', style: AppTheme.brandingFont(fontSize: 44, color: AppColors.white)),
                ),
              ),
              const SizedBox(height: 12),
              FadeTransition(
                opacity: textAnim,
                child: Column(children: [
                  Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.white)),
                  const SizedBox(height: 6),
                  Text(subtitle, style: TextStyle(fontSize: 14, color: AppColors.white.withOpacity(0.75))),
                ]),
              ),
              const SizedBox(height: 48),
              FadeTransition(opacity: textAnim, child: _LoadingDots(color: dotsColor)),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Commuter Login Splash ─────────────────────────────────────────────────

class CommuterLoginSplash extends StatefulWidget {
  const CommuterLoginSplash({Key? key}) : super(key: key);

  @override
  State<CommuterLoginSplash> createState() => _CommuterLoginSplashState();
}

class _CommuterLoginSplashState extends _BaseLoginSplashState<CommuterLoginSplash> {
  @override
  Widget destination() => const CommuterHome();

  @override
  Widget buildContent(BuildContext context) => buildSplashBody(
    gradientColors: const [AppColors.primaryBlue, Color(0xFF1A3A6B)],
    icon: Icons.directions_walk,
    iconColor: AppColors.white,
    iconBg: AppColors.white.withOpacity(0.15),
    title: 'Welcome back, Pasahero!',
    subtitle: 'tara trike na tayo!',
    dotsColor: AppColors.white,
  );
}

// ─── Driver Login Splash ───────────────────────────────────────────────────

class DriverLoginSplash extends StatefulWidget {
  const DriverLoginSplash({Key? key}) : super(key: key);

  @override
  State<DriverLoginSplash> createState() => _DriverLoginSplashState();
}

class _DriverLoginSplashState extends _BaseLoginSplashState<DriverLoginSplash> {
  @override
  Widget destination() => const DriverDashboard();

  @override
  Widget buildContent(BuildContext context) => buildSplashBodyWithImageIcon(
    gradientColors: const [AppColors.primaryBlue, Color(0xFF1A3A6B)],
    imagePath: 'assets/images/tlogo.png',
    iconBg: AppColors.white.withOpacity(0.15),
    title: 'Welcome back, Kuya Driver!',
    subtitle: 'Ready ka na ba mamasada?',
    dotsColor: AppColors.white,
  );
}

// ─── Admin Login Splash ────────────────────────────────────────────────────

class AdminLoginSplash extends StatefulWidget {
  const AdminLoginSplash({Key? key}) : super(key: key);

  @override
  State<AdminLoginSplash> createState() => _AdminLoginSplashState();
}

class _AdminLoginSplashState extends _BaseLoginSplashState<AdminLoginSplash> {
  @override
  Widget destination() => const AdminDashboard();

  @override
  Widget buildContent(BuildContext context) => buildSplashBody(
    gradientColors: const [Color(0xFF2D2D2D), Color(0xFF111111)],
    icon: Icons.admin_panel_settings,
    iconColor: AppColors.secondaryRed,
    iconBg: AppColors.white.withOpacity(0.1),
    iconBorder: AppColors.secondaryRed.withOpacity(0.6),
    title: 'Admin Portal',
    subtitle: 'Welcome back.',
    dotsColor: AppColors.secondaryRed,
  );
}