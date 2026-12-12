import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_icons.dart';
import '../../core/utils/validators.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_snack.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/auth_scaffold.dart';
import 'auth_controller.dart';

/// "Reset Password" from the reference UI, used while signed in
/// (Settings > Change Password). Requires the current password.
class ChangePasswordView extends StatefulWidget {
  const ChangePasswordView({super.key});

  @override
  State<ChangePasswordView> createState() => _ChangePasswordViewState();
}

class _ChangePasswordViewState extends State<ChangePasswordView> {
  final _auth = Get.find<AuthController>();
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (await _auth.changePassword(_current.text, _new.text)) {
      AppSnack.success('Password updated.');
      Get.back();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      showBack: true,
      hero: const HeroIcon(icon: AppIcons.shield),
      title: 'Change Password',
      subtitle: 'Enter your current password and choose a new one.',
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            PasswordField(
              controller: _current,
              hint: 'Current Password',
              validator: (v) => Validators.required(v, 'Current password'),
            ),
            const SizedBox(height: 14),
            PasswordField(
              controller: _new,
              hint: 'New Password',
              validator: Validators.password,
            ),
            const SizedBox(height: 14),
            PasswordField(
              controller: _confirm,
              hint: 'Confirm Password',
              validator: Validators.confirmPassword(() => _new.text),
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 24),
            Obx(() => AppButton(
                  label: 'Update Password',
                  isLoading: _auth.isLoading.value,
                  onPressed: _submit,
                )),
          ],
        ),
      ),
    );
  }
}
