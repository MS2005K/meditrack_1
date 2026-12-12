import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_colors.dart';
import '../../core/constants/app_icons.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/notification_item.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_dialogs.dart';
import '../../widgets/app_top_bar.dart';
import '../../widgets/state_views.dart';
import 'notification_controller.dart';

class NotificationsView extends GetView<NotificationController> {
  const NotificationsView({super.key});

  static (IconData, Color, Color) _style(String category) {
    switch (category) {
      case NotificationItem.reminder:
        return (AppIcons.reminder, AppColors.secondary, AppColors.secondaryLight);
      case NotificationItem.appointment:
        return (AppIcons.calendar, AppColors.primary, AppColors.primaryLight);
      case NotificationItem.tip:
        return (AppIcons.tips, AppColors.warning, AppColors.warningLight);
      default:
        return (AppIcons.info, AppColors.primary, AppColors.primaryLight);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppTopBar(
        title: 'Notifications',
        actions: [
          IconButton(
            tooltip: 'Mark all as read',
            icon: const Icon(AppIcons.markRead, color: AppColors.primary),
            onPressed: controller.markAllRead,
          ),
          IconButton(
            tooltip: 'Clear all',
            icon: const Icon(AppIcons.delete, color: AppColors.error),
            onPressed: () async {
              if (controller.items.isEmpty) return;
              final ok = await confirmDialog(
                title: 'Clear notifications?',
                message: 'All notifications will be removed.',
                confirmLabel: 'Clear',
                icon: AppIcons.delete,
                destructive: true,
              );
              if (ok) await controller.clearAll();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          _FilterRow(controller: controller),
          Expanded(
            child: Obx(() {
              final visible = controller.visible;
              return StatusBody(
                status: controller.status.value,
                error: controller.errorText.value,
                isEmpty: visible.isEmpty,
                onRetry: controller.load,
                empty: const EmptyView(
                  icon: AppIcons.notificationsOutline,
                  title: 'No notifications',
                  message: 'Reminders and updates will appear here.',
                ),
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  itemCount: visible.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _Tile(
                    item: visible[i],
                    onTap: () => controller.markRead(visible[i].id),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({required this.controller});

  final NotificationController controller;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      child: Obx(() => Row(
            children: [
              for (final f in NotificationFilter.values) ...[
                ChoiceChip(
                  label: Text(switch (f) {
                    NotificationFilter.all => 'All (${controller.items.length})',
                    NotificationFilter.unread => 'Unread',
                    NotificationFilter.read => 'Read',
                  }),
                  selected: controller.filter.value == f,
                  onSelected: (_) => controller.filter.value = f,
                ),
                const SizedBox(width: 8),
              ],
            ],
          )),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.item, required this.onTap});

  final NotificationItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final (icon, color, background) = NotificationsView._style(item.category);
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          IconBadge(icon: icon, color: color, background: background, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title,
                    style: theme.titleSmall?.copyWith(
                        fontWeight:
                            item.isRead ? FontWeight.w500 : FontWeight.w800)),
                Text(item.body, style: theme.bodySmall),
                Text(Fmt.relative(item.createdAt), style: theme.bodySmall),
              ],
            ),
          ),
          if (!item.isRead)
            const CircleAvatar(radius: 5, backgroundColor: AppColors.primary),
        ],
      ),
    );
  }
}
