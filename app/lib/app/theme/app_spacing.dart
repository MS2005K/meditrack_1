import 'package:flutter/material.dart';

import 'app_colors.dart';

abstract final class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;

  /// Horizontal padding of every full-screen page.
  static const page = EdgeInsets.symmetric(horizontal: 20);
}

abstract final class AppRadius {
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 24.0;
  static BorderRadius get card => BorderRadius.circular(md);
  static BorderRadius get large => BorderRadius.circular(lg);
}

abstract final class AppShadows {
  static const card = [
    BoxShadow(color: Color(0x141976D2), blurRadius: 18, offset: Offset(0, 6)),
  ];
  static const soft = [
    BoxShadow(color: Color(0x0F172B4D), blurRadius: 10, offset: Offset(0, 3)),
  ];
  static const none = <BoxShadow>[];

  /// Border used by cards/inputs so they stay visible on white backgrounds.
  static const borderSide = BorderSide(color: AppColors.border);
}
