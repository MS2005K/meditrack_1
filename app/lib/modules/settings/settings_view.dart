import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_icons.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/app_top_bar.dart';
import '../../widgets/profile_widgets.dart';
import 'appearance_controller.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  void _showLanguage() {
    Get.bottomSheet<void>(
      SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Language', style: Get.textTheme.titleLarge),
              const SizedBox(height: 8),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('English'),
                trailing: Icon(AppIcons.check, color: AppColors.primary),
              ),
              Text('More languages will be added in future updates.',
                  style: Get.textTheme.bodySmall),
            ],
          ),
        ),
      ),
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    );
  }

  void _showAbout(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: AppConstants.appName,
      applicationVersion: AppConstants.version,
      applicationIcon: const AppLogo(size: 44),
      children: const [
        SizedBox(height: 8),
        Text(AppConstants.tagline),
        SizedBox(height: 8),
        Text(AppConstants.emergencyNotice),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final appearance = Get.find<AppearanceController>();
    return Scaffold(
      appBar: const AppTopBar(title: 'Settings'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          MenuSection(
            title: 'Account Settings',
            children: [
              MenuTile(
                icon: AppIcons.lock,
                title: 'Change Password',
                onTap: () => Get.toNamed(Routes.changePassword),
              ),
              MenuTile(
                icon: AppIcons.privacy,
                title: 'Privacy & Terms',
                onTap: () => Get.toNamed(Routes.privacy),
              ),
              MenuTile(
                icon: AppIcons.notificationsOutline,
                title: 'Notification Preferences',
                onTap: () => Get.toNamed(Routes.notificationPrefs),
              ),
            ],
          ),
          const SizedBox(height: 20),
          MenuSection(
            title: 'App Settings',
            children: [
              MenuTile(
                icon: AppIcons.language,
                title: 'Language',
                trailingText: 'English',
                onTap: _showLanguage,
              ),
              Obx(() => MenuTile(
                    icon: AppIcons.appearance,
                    title: 'Text Size',
                    trailingText: appearance.label,
                    onTap: () => Get.toNamed(Routes.appearance),
                  )),
            ],
          ),
          const SizedBox(height: 20),
          MenuSection(
            title: 'Help & Support',
            children: [
              MenuTile(
                icon: AppIcons.help,
                title: 'FAQs & Help',
                onTap: () => Get.toNamed(Routes.faqs),
              ),
              MenuTile(
                icon: AppIcons.support,
                title: 'Contact Support',
                onTap: () => Get.toNamed(Routes.contactSupport),
              ),
              MenuTile(
                icon: AppIcons.info,
                title: 'About MediTrack',
                onTap: () => _showAbout(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
