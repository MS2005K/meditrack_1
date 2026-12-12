import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../core/constants/app_icons.dart';
import '../../core/utils/formatters.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_dialogs.dart';
import '../../widgets/app_top_bar.dart';
import '../../widgets/profile_widgets.dart';
import '../authentication/auth_controller.dart';

class ProfileView extends GetView<AuthController> {
  const ProfileView({super.key});

  Future<void> _logout() async {
    final ok = await confirmDialog(
      title: 'Logout',
      message: 'Are you sure you want to logout from MediTrack?',
      confirmLabel: 'Logout',
      destructive: true,
    );
    if (ok) await controller.signOut();
  }

  Future<void> _deleteAccount() async {
    final ok = await confirmDialog(
      title: 'Delete account?',
      message:
          'Your account and all your medicines, appointments and records will be permanently deleted.',
      confirmLabel: 'Delete',
      icon: AppIcons.delete,
      destructive: true,
    );
    if (ok) await controller.deleteAccount();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppTopBar(
        title: 'My Profile',
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(AppIcons.settings, color: AppColors.primary),
            onPressed: () => Get.toNamed(Routes.settings),
          ),
        ],
      ),
      body: Obx(() {
        final user = controller.currentUser.value;
        if (user == null) return const SizedBox.shrink();
        final theme = Theme.of(context).textTheme;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Center(child: UserAvatar(name: user.name, radius: 52)),
            const SizedBox(height: 14),
            Text(user.name,
                textAlign: TextAlign.center, style: theme.titleLarge),
            Text(user.email,
                textAlign: TextAlign.center, style: theme.bodySmall),
            const SizedBox(height: 10),
            Center(child: _VerifiedChip(verified: user.emailVerified)),
            const SizedBox(height: 20),
            AppCard(
              child: Column(
                children: [
                  InfoRow(
                    icon: AppIcons.phone,
                    label: 'Phone Number',
                    value: user.phone ?? 'Not added',
                  ),
                  const Divider(),
                  InfoRow(
                    icon: AppIcons.calendarOutline,
                    label: 'Join Date',
                    value: Fmt.date(user.createdAt),
                  ),
                  const Divider(),
                  InfoRow(
                    icon: AppIcons.bio,
                    label: 'Bio',
                    value: user.bio ?? 'Not added',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AppButton(
              label: 'Edit Profile',
              icon: AppIcons.edit,
              onPressed: () => Get.toNamed(Routes.editProfile),
            ),
            const SizedBox(height: 16),
            MenuSection(
              title: 'Shortcuts',
              children: [
                MenuTile(
                  icon: AppIcons.records,
                  title: 'Health Records',
                  onTap: () => Get.toNamed(Routes.records),
                ),
                MenuTile(
                  icon: AppIcons.reminder,
                  title: 'Reminders',
                  onTap: () => Get.toNamed(Routes.reminders),
                ),
                MenuTile(
                  icon: AppIcons.notificationsOutline,
                  title: 'Notifications',
                  onTap: () => Get.toNamed(Routes.notifications),
                ),
                MenuTile(
                  icon: AppIcons.settings,
                  title: 'Settings',
                  onTap: () => Get.toNamed(Routes.settings),
                ),
                MenuTile(
                  icon: AppIcons.logout,
                  title: 'Logout',
                  color: AppColors.error,
                  onTap: _logout,
                ),
              ],
            ),
            const SizedBox(height: 16),
            AppButton(
              label: 'Delete Account',
              kind: AppButtonKind.danger,
              onPressed: _deleteAccount,
            ),
          ],
        );
      }),
    );
  }
}

class _VerifiedChip extends StatelessWidget {
  const _VerifiedChip({required this.verified});

  final bool verified;

  @override
  Widget build(BuildContext context) {
    final color = verified ? AppColors.success : AppColors.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(verified ? AppIcons.check : AppIcons.info, size: 16, color: color),
          const SizedBox(width: 6),
          Text(verified ? 'Verified' : 'Not verified',
              style: TextStyle(color: color, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
