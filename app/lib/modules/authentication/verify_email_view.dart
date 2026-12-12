import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../core/constants/app_icons.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_snack.dart';
import '../../widgets/auth_scaffold.dart';
import 'auth_controller.dart';
import 'verify_email_controller.dart';

/// Firebase verifies email through a LINK (decision O3), so this screen lets
/// the user open that link in their mail app, then tap "I've verified".
class VerifyEmailView extends GetView<VerifyEmailController> {
  const VerifyEmailView({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();
    return AuthScaffold(
      hero: const HeroIcon(icon: AppIcons.email, badge: true),
      title: 'Verify Your Email',
      subtitle: 'We sent a verification link to',
      child: Column(
        children: [
          Obx(() => Text(
                auth.currentUser.value?.email ?? '',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(color: AppColors.primary),
                textAlign: TextAlign.center,
              )),
          const SizedBox(height: 8),
          const Text(
            'Open the link in that email, then come back and tap the button below.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 28),
          Obx(() => AppButton(
                label: "I've verified my email",
                isLoading: auth.isLoading.value,
                onPressed: () async {
                  if (await auth.checkVerified()) {
                    Get.offAllNamed(Routes.home);
                  } else if (!auth.isLoading.value) {
                    AppSnack.info('Email not verified yet. Open the link first.');
                  }
                },
              )),
          const SizedBox(height: 16),
          Obx(() {
            final canResend = controller.canResend;
            return TextButton(
              onPressed: canResend
                  ? () async {
                      if (await auth.resendVerification()) {
                        controller.startCooldown();
                        AppSnack.success('Verification email sent.');
                      }
                    }
                  : null,
              child: Text(canResend
                  ? 'Resend email'
                  : 'Resend in 00:${controller.secondsLeft.value.toString().padLeft(2, '0')}'),
            );
          }),
          TextButton(
            onPressed: auth.signOut,
            child: const Text('Back to Login'),
          ),
        ],
      ),
    );
  }
}
