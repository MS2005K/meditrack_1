import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../widgets/app_background.dart';
import '../../widgets/app_logo.dart';
import '../authentication/auth_controller.dart';

/// Splash: logo, name, tagline, ECG line and loader only (no people images).
class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..addStatusListener(_onStatus);

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    final auth = Get.find<AuthController>();
    Get.offAllNamed(auth.isSignedIn ? auth.landingRoute : Routes.login);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(flex: 3),
              const AppLogo(size: 130, showName: true, nameSize: 46),
              const SizedBox(height: 14),
              const Text(
                AppConstants.tagline,
                style: TextStyle(
                  fontSize: 20,
                  height: 1.3,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const Spacer(flex: 2),
              RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (_, _) => CustomPaint(
                    size: const Size(double.infinity, 90),
                    painter: _EcgPainter(_controller.value),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 48),
                child: Column(
                  children: [
                    const Text('Loading...',
                        style: TextStyle(color: AppColors.textSecondary)),
                    const SizedBox(height: 8),
                    AnimatedBuilder(
                      animation: _controller,
                      builder: (_, _) => ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: _controller.value,
                          minHeight: 6,
                          backgroundColor: AppColors.primaryLight,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}

/// Draws an ECG pulse line progressively as [progress] goes 0 -> 1.
class _EcgPainter extends CustomPainter {
  _EcgPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final mid = size.height / 2;
    final path = Path()
      ..moveTo(0, mid)
      ..lineTo(w * 0.28, mid)
      ..lineTo(w * 0.33, mid - size.height * 0.12)
      ..lineTo(w * 0.38, mid)
      ..lineTo(w * 0.42, mid)
      ..lineTo(w * 0.45, mid + size.height * 0.14)
      ..lineTo(w * 0.50, mid - size.height * 0.46)
      ..lineTo(w * 0.55, mid + size.height * 0.30)
      ..lineTo(w * 0.58, mid)
      ..lineTo(w * 0.64, mid)
      ..lineTo(w * 0.70, mid - size.height * 0.16)
      ..lineTo(w * 0.76, mid)
      ..lineTo(w, mid);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..shader = const LinearGradient(
        colors: [Color(0x001976D2), AppColors.primary, AppColors.secondary],
        stops: [0, 0.35, 1],
      ).createShader(Rect.fromLTWH(0, 0, w, size.height));

    for (final metric in path.computeMetrics()) {
      canvas.drawPath(metric.extractPath(0, metric.length * progress), paint);
    }
  }

  @override
  bool shouldRepaint(_EcgPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
