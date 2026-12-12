import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_icons.dart';
import '../../core/utils/validators.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_snack.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/auth_scaffold.dart';
import 'auth_controller.dart';

class ForgotPasswordView extends StatefulWidget {
  const ForgotPasswordView({super.key});

  @override
  State<ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<ForgotPasswordView> {
  final _auth = Get.find<AuthController>();
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (await _auth.sendPasswordReset(_email.text)) {
      AppSnack.success('If this email has an account, a reset link was sent.');
      Get.back();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      showBack: true,
      hero: const HeroIcon(icon: AppIcons.lock),
      title: 'Forgot Password?',
      subtitle: "Enter your email and we'll send you a reset link.",
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            AppTextField(
              controller: _email,
              hint: 'Email Address',
              icon: AppIcons.email,
              keyboardType: TextInputType.emailAddress,
              validator: Validators.email,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 20),
            Obx(() => AppButton(
                  label: 'Send Reset Link',
                  isLoading: _auth.isLoading.value,
                  onPressed: _submit,
                )),
            const SizedBox(height: 8),
            TextButton(onPressed: Get.back, child: const Text('Back to Login')),
          ],
        ),
      ),
    );
  }
}
