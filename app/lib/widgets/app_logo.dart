import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../app/theme/app_colors.dart';
import '../core/constants/app_constants.dart';

/// The MediTrack logo: heart+ECG symbol (SVG) with optional name and tagline.
/// This is the ONLY place the logo is drawn, so it is identical everywhere.
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 72,
    this.showName = false,
    this.showTagline = false,
    this.nameSize,
  });

  final double size;
  final bool showName;
  final bool showTagline;
  final double? nameSize;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SvgPicture.asset(
          AppConstants.logoAsset,
          width: size,
          height: size,
          semanticsLabel: 'MediTrack logo',
        ),
        if (showName) ...[
          SizedBox(height: size * 0.12),
          Text(
            AppConstants.appName,
            style: TextStyle(
              fontSize: nameSize ?? size * 0.45,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
              letterSpacing: -0.5,
            ),
          ),
        ],
        if (showTagline) ...[
          const SizedBox(height: 4),
          const Text(
            AppConstants.tagline,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ],
    );
  }
}
