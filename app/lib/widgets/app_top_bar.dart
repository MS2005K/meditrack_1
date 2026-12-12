import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app/theme/app_colors.dart';
import '../core/constants/app_icons.dart';

/// Standard app bar: rounded back button (when the route can pop), centered
/// title and optional trailing actions.
class AppTopBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTopBar({
    super.key,
    required this.title,
    this.actions,
    this.showBack = true,
  });

  final String title;
  final List<Widget>? actions;
  final bool showBack;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(title),
      automaticallyImplyLeading: false,
      leading: showBack && Navigator.of(context).canPop()
          ? IconButton(
              tooltip: 'Back',
              icon: const Icon(AppIcons.back, size: 20),
              color: AppColors.primary,
              onPressed: Get.back,
            )
          : null,
      actions: actions,
    );
  }
}
