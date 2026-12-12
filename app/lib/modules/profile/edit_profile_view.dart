import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_icons.dart';
import '../../core/utils/text_utils.dart';
import '../../core/utils/validators.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_snack.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/app_top_bar.dart';
import '../../widgets/profile_widgets.dart';
import '../authentication/auth_controller.dart';

class EditProfileView extends StatefulWidget {
  const EditProfileView({super.key});

  @override
  State<EditProfileView> createState() => _EditProfileViewState();
}

class _EditProfileViewState extends State<EditProfileView> {
  final _auth = Get.find<AuthController>();
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: _auth.currentUser.value?.name);
  late final _email = TextEditingController(text: _auth.currentUser.value?.email);
  late final _phone = TextEditingController(text: _auth.currentUser.value?.phone);
  late final _bio = TextEditingController(text: _auth.currentUser.value?.bio);

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await _auth.updateProfile(
      name: _name.text,
      phone: _phone.text.nullIfBlank,
      bio: _bio.text.nullIfBlank,
    );
    if (ok) {
      AppSnack.success('Profile updated.');
      Get.back();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppTopBar(title: 'Edit Profile'),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                UserAvatar(name: _name.text, radius: 48),
                const SizedBox(height: 24),
                AppTextField(
                  controller: _name,
                  label: 'Full Name',
                  hint: 'Full Name',
                  icon: AppIcons.user,
                  textCapitalization: TextCapitalization.words,
                  validator: Validators.name,
                ),
                const SizedBox(height: 16),
                // Email is the Firebase login identity, so it is read-only.
                AppTextField(
                  controller: _email,
                  label: 'Email Address',
                  hint: 'Email Address',
                  icon: AppIcons.email,
                  readOnly: true,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _phone,
                  label: 'Phone Number',
                  hint: '+92 300 1234567',
                  icon: AppIcons.phone,
                  keyboardType: TextInputType.phone,
                  validator: Validators.optionalPhone,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _bio,
                  label: 'Bio',
                  hint: 'Tell us a little about yourself',
                  icon: AppIcons.bio,
                  maxLines: 3,
                  maxLength: 160,
                  validator: Validators.maxLength(160, 'Bio'),
                  textInputAction: TextInputAction.newline,
                ),
                const SizedBox(height: 24),
                Obx(() => AppButton(
                      label: 'Save Changes',
                      isLoading: _auth.isLoading.value,
                      onPressed: _save,
                    )),
                const SizedBox(height: 12),
                AppButton(
                  label: 'Cancel',
                  kind: AppButtonKind.secondary,
                  onPressed: Get.back,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
