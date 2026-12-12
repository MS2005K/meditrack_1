import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../core/constants/app_icons.dart';
import '../../core/utils/validators.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/app_snack.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/auth_scaffold.dart';
import 'auth_controller.dart';

class SignupView extends StatefulWidget {
  const SignupView({super.key});

  @override
  State<SignupView> createState() => _SignupViewState();
}

class _SignupViewState extends State<SignupView> {
  final _auth = Get.find<AuthController>();
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _agreed = false;
  bool _showTermsError = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final valid = _formKey.currentState!.validate();
    setState(() => _showTermsError = !_agreed);
    if (!valid || !_agreed) return;

    final phone = _phone.text.trim();
    final ok = await _auth.signUp(
      name: _name.text,
      email: _email.text,
      password: _password.text,
      phone: phone.isEmpty ? null : phone,
    );
    if (ok) {
      AppSnack.success('Account created. Please verify your email.');
      Get.offAllNamed(_auth.landingRoute);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      showBack: true,
      hero: const AppLogo(size: 60),
      title: 'Create Your Account',
      subtitle: 'Join us for better healthcare',
      child: Form(
        key: _formKey,
        child: AutofillGroup(
          child: Column(
            children: [
              AppTextField(
                controller: _name,
                hint: 'Full Name',
                icon: AppIcons.user,
                validator: Validators.name,
                textCapitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.name],
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _email,
                hint: 'Email Address',
                icon: AppIcons.email,
                keyboardType: TextInputType.emailAddress,
                validator: Validators.email,
                autofillHints: const [AutofillHints.email],
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _phone,
                hint: 'Phone Number (optional)',
                icon: AppIcons.phone,
                keyboardType: TextInputType.phone,
                validator: Validators.optionalPhone,
                autofillHints: const [AutofillHints.telephoneNumber],
              ),
              const SizedBox(height: 14),
              PasswordField(
                controller: _password,
                validator: Validators.password,
                autofillHints: const [AutofillHints.newPassword],
              ),
              const SizedBox(height: 14),
              PasswordField(
                controller: _confirm,
                hint: 'Confirm Password',
                validator: Validators.confirmPassword(() => _password.text),
                textInputAction: TextInputAction.done,
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Checkbox(
                    value: _agreed,
                    onChanged: (v) => setState(() {
                      _agreed = v ?? false;
                      _showTermsError = false;
                    }),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text('I agree to the '),
                          GestureDetector(
                            onTap: () => Get.toNamed(Routes.privacy),
                            child: const Text(
                              'Terms & Conditions and Privacy Policy',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (_showTermsError)
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: EdgeInsets.only(left: 12, bottom: 4),
                    child: Text(
                      'Please accept the terms to continue',
                      style: TextStyle(color: AppColors.error, fontSize: 12.5),
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              Obx(() => AppButton(
                    label: 'Sign Up',
                    isLoading: _auth.isLoading.value,
                    onPressed: _submit,
                  )),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Already have an account?'),
                  TextButton(onPressed: Get.back, child: const Text('Login')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
