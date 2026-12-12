import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app/theme/app_colors.dart';
import '../core/constants/app_icons.dart';
import 'app_background.dart';

/// Shared layout of all authentication screens: light background, optional
/// back button, hero (logo/icon), title, subtitle and a scrollable body that
/// moves above the keyboard.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.hero,
    this.showBack = false,
  });

  final String title;
  final String? subtitle;
  final Widget? hero;
  final bool showBack;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              if (showBack)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 0, 0),
                    child: IconButton.outlined(
                      tooltip: 'Back',
                      onPressed: Get.back,
                      icon: const Icon(AppIcons.back, size: 18),
                      color: AppColors.primary,
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.surface,
                        side: const BorderSide(color: AppColors.border),
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                  child: Column(
                    children: [
                      if (hero != null) ...[hero!, const SizedBox(height: 16)],
                      Text(title,
                          style: theme.headlineMedium,
                          textAlign: TextAlign.center),
                      if (subtitle != null) ...[
                        const SizedBox(height: 8),
                        Text(subtitle!,
                            style: theme.bodyMedium
                                ?.copyWith(color: AppColors.textSecondary),
                            textAlign: TextAlign.center),
                      ],
                      const SizedBox(height: 28),
                      child,
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Big gradient rounded-square icon used as hero on auth screens
/// (lock, mail, shield). [badge] adds a small green check like the reference.
class HeroIcon extends StatelessWidget {
  const HeroIcon({super.key, required this.icon, this.badge = false});

  final IconData icon;
  final bool badge;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 112,
      height: 104,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              gradient: AppColors.heroGradient,
              borderRadius: BorderRadius.circular(28),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x331976D2),
                  blurRadius: 20,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: Icon(icon, size: 48, color: Colors.white),
          ),
          if (badge)
            const Positioned(
              right: 0,
              bottom: 0,
              child: CircleAvatar(
                radius: 18,
                backgroundColor: Colors.white,
                child: Icon(AppIcons.check, color: AppColors.success, size: 30),
              ),
            ),
        ],
      ),
    );
  }
}
