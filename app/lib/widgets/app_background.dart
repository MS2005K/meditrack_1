import 'package:flutter/material.dart';

import '../app/theme/app_colors.dart';
import '../core/constants/app_icons.dart';

/// Light-blue gradient page background with faint medical-cross decorations
/// (used by splash and auth screens). Decorations are const + non-interactive.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppColors.pageGradient),
      child: Stack(
        children: [
          const Positioned(
            top: 90,
            right: -14,
            child: _Cross(size: 54, opacity: 0.10),
          ),
          const Positioned(
            bottom: 120,
            left: 18,
            child: _Cross(size: 34, opacity: 0.08),
          ),
          const Positioned(
            top: -60,
            left: -60,
            child: _Blob(size: 220, opacity: 0.08),
          ),
          const Positioned(
            bottom: -80,
            right: -70,
            child: _Blob(size: 260, opacity: 0.07),
          ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

class _Cross extends StatelessWidget {
  const _Cross({required this.size, required this.opacity});

  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Icon(
        AppIcons.add,
        size: size,
        color: AppColors.primary.withValues(alpha: opacity * 2),
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({required this.size, required this.opacity});

  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.primary.withValues(alpha: opacity),
        ),
      ),
    );
  }
}
