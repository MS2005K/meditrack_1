import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_colors.dart';
import '../../core/constants/app_icons.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/reminder.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_dialogs.dart';
import '../../widgets/app_top_bar.dart';
import '../../widgets/state_views.dart';
import '../medicines/medicine_controller.dart';
import 'reminder_controller.dart';
import 'reminder_sheet.dart';

class RemindersView extends GetView<ReminderController> {
  const RemindersView({super.key});

  @override
  Widget build(BuildContext context) {
    final medicines = Get.find<MedicineController>();
    return Scaffold(
      appBar: const AppTopBar(title: 'Reminders'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showReminderSheet(),
        icon: const Icon(AppIcons.add),
        label: const Text('Add'),
      ),
      body: Obx(() => StatusBody(
            status: controller.status.value,
            error: controller.errorText.value,
            isEmpty: controller.items.isEmpty,
            onRetry: controller.load,
            empty: EmptyView(
              icon: AppIcons.reminder,
              title: 'No reminders yet',
              message: medicines.items.isEmpty
                  ? 'Add a medicine first, then set reminders for it.'
                  : 'Set a reminder so you never miss a dose.',
              actionLabel: medicines.items.isEmpty ? null : 'Add reminder',
              onAction: () => showReminderSheet(),
            ),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
              itemCount: controller.items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, i) => ReminderTile(
                reminder: controller.items[i],
                showMedicine: true,
              ),
            ),
          )),
    );
  }
}

/// One reminder row: time, days, on/off switch, delete.
class ReminderTile extends StatelessWidget {
  const ReminderTile({
    super.key,
    required this.reminder,
    this.showMedicine = false,
  });

  final Reminder reminder;
  final bool showMedicine;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ReminderController>();
    final medicineName =
        Get.find<MedicineController>().byId(reminder.medicineId)?.name;
    final theme = Theme.of(context).textTheme;
    final time = Fmt.time(context, Fmt.parseTimeKey(reminder.time));
    final days = reminder.isEveryDay
        ? 'Every day'
        : reminder.days.map((d) => Reminder.dayLabels[d - 1]).join(', ');

    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(time, style: theme.titleLarge),
                if (showMedicine && medicineName != null)
                  Text(medicineName,
                      style: theme.titleSmall
                          ?.copyWith(color: AppColors.primary)),
                Text(days, style: theme.bodySmall),
              ],
            ),
          ),
          Switch(
            value: reminder.enabled,
            onChanged: (on) => controller.toggle(reminder, on),
          ),
          IconButton(
            tooltip: 'Delete reminder',
            icon: const Icon(AppIcons.delete, color: AppColors.error),
            onPressed: () async {
              final ok = await confirmDialog(
                title: 'Delete reminder?',
                message: 'This reminder will be removed.',
                confirmLabel: 'Delete',
                icon: AppIcons.delete,
                destructive: true,
              );
              if (ok) await controller.remove(reminder.id!);
            },
          ),
        ],
      ),
    );
  }
}
