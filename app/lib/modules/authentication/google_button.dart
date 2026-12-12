import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_colors.dart';
import '../../core/constants/app_icons.dart';
import 'auth_controller.dart';

/// Round "Continue with Google" button shared by login and signup.
class GoogleButton extends StatelessWidget {
  const GoogleButton({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();
    return Semantics(
      button: true,
      label: 'Continue with Google',
      child: InkResponse(
        radius: 34,
        onTap: () async {
          if (await auth.signInWithGoogle()) {
            Get.offAllNamed(auth.landingRoute);
          }
        },
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border),
            boxShadow: const [
              BoxShadow(
                color: Color(0x14172B4D),
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: const Icon(AppIcons.google, size: 40, color: AppColors.error),
        ),
      ),
    );
  }
}
