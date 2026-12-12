import 'package:flutter/material.dart';

/// Single source of truth for colors (values taken from the reference UI).
abstract final class AppColors {
  static const primary = Color(0xFF1976D2);
  static const primaryDark = Color(0xFF0D5CB0);
  static const primaryLight = Color(0xFFE8F1FB);
  static const secondary = Color(0xFF00A896);
  static const secondaryLight = Color(0xFFE0F5F2);
  static const background = Color(0xFFF7F9FC);
  static const surface = Color(0xFFFFFFFF);
  static const textPrimary = Color(0xFF172B4D);
  static const textSecondary = Color(0xFF6B7A90);
  static const border = Color(0xFFE3EAF3);
  static const success = Color(0xFF4CAF50);
  static const successLight = Color(0xFFE8F5E9);
  static const warning = Color(0xFFF59E0B);
  static const warningLight = Color(0xFFFEF3E0);
  static const error = Color(0xFFE53935);
  static const errorLight = Color(0xFFFDECEA);

  /// Blue hero card / splash accents.
  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1E88E5), primary, Color(0xFF00A3B8)],
  );

  /// Soft page background used behind auth screens.
  static const pageGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFEAF3FD), Color(0xFFFFFFFF)],
  );
}
