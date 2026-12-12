import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app/theme/app_colors.dart';
import '../core/constants/app_icons.dart';

/// Consistent success/error toasts. Never pass raw exception text here.
abstract final class AppSnack {
  static void success(String message) =>
      _show(message, AppColors.success, AppIcons.check);

  static void error(String message) =>
      _show(message, AppColors.error, AppIcons.error);

  static void info(String message) =>
      _show(message, AppColors.primary, AppIcons.info);

  /// Message with an Undo button that disappears after [seconds]. Used right
  /// after "Taken", so a mistake can be fixed now but not later.
  static void undo(String message, VoidCallback onUndo, {int seconds = 10}) {
    Get.closeAllSnackbars();
    Get.rawSnackbar(
      messageText: Text(message, style: const TextStyle(color: Colors.white)),
      icon: const Icon(AppIcons.check, color: Colors.white),
      backgroundColor: AppColors.success,
      margin: const EdgeInsets.all(16),
      borderRadius: 14,
      duration: Duration(seconds: seconds),
      snackPosition: SnackPosition.BOTTOM,
      mainButton: TextButton(
        onPressed: () {
          Get.closeAllSnackbars();
          onUndo();
        },
        child: const Text('UNDO',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
      ),
    );
  }

  /// Banner at the top for a notification that arrives while the app is open.
  static void banner(String title, String body, {VoidCallback? onTap}) {
    Get.closeAllSnackbars();
    Get.rawSnackbar(
      titleText: Text(title,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      messageText: Text(body, style: const TextStyle(color: Colors.white)),
      icon: const Icon(AppIcons.notifications, color: Colors.white),
      backgroundColor: AppColors.primary,
      margin: const EdgeInsets.all(12),
      borderRadius: 14,
      duration: const Duration(seconds: 5),
      snackPosition: SnackPosition.TOP,
      onTap: onTap == null ? null : (_) => onTap(),
    );
  }

  static void _show(String message, Color color, IconData icon) {
    Get.closeAllSnackbars();
    Get.rawSnackbar(
      messageText: Text(message, style: const TextStyle(color: Colors.white)),
      icon: Icon(icon, color: Colors.white),
      backgroundColor: color,
      margin: const EdgeInsets.all(16),
      borderRadius: 14,
      duration: const Duration(seconds: 3),
      snackPosition: SnackPosition.BOTTOM,
    );
  }
}
