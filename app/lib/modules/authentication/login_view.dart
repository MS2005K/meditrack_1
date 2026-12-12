import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../core/constants/app_icons.dart';
import '../../core/utils/validators.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/auth_scaffold.dart';
import 'auth_controller.dart';
import 'google_button.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _auth = Get.find<AuthController>();
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: _auth.rememberedEmail);
  final _password = TextEditingController();
  late bool _remember = _auth.rememberedEmail != null;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final ok =
        await _auth.signIn(_email.text, _password.text, remember: _remember);
    if (ok) Get.offAllNamed(_auth.landingRoute);
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      hero: const AppLogo(size: 76, showName: true, nameSize: 34),
      title: 'Welcome Back!',
      subtitle: 'Sign in to continue',
      child: Form(
        key: _formKey,
        child: AutofillGroup(
          child: Column(
            children: [
              AppTextField(
                controller: _email,
                hint: 'Email Address',
                icon: AppIcons.email,
                keyboardType: TextInputType.emailAddress,
                validator: Validators.email,
                autofillHints: const [AutofillHints.email],
              ),
              const SizedBox(height: 14),
              PasswordField(
                controller: _password,
                validator: (v) => Validators.required(v, 'Password'),
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                autofillHints: const [AutofillHints.password],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Checkbox(
                    value: _remember,
                    onChanged: (v) => setState(() => _remember = v ?? false),
                  ),
                  const Text('Remember me'),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Get.toNamed(Routes.forgotPassword),
                    child: const Text('Forgot Password?'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Obx(() => AppButton(
                    label: 'Login',
                    isLoading: _auth.isLoading.value,
                    onPressed: _submit,
                  )),
              const SizedBox(height: 22),
              const Text('Or continue with',
                  style: TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 14),
              const GoogleButton(),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("Don't have an account?"),
                  TextButton(
                    onPressed: () => Get.toNamed(Routes.signup),
                    child: const Text('Sign Up'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
