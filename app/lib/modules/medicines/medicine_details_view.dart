import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../core/constants/app_icons.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/treatment_duration.dart';
import '../../data/models/medicine.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_dialogs.dart';
import '../../widgets/app_snack.dart';
import '../../widgets/app_top_bar.dart';
import '../../widgets/profile_widgets.dart';
import '../../widgets/state_views.dart';
import '../reminders/reminder_controller.dart';
import '../reminders/reminder_sheet.dart';
import '../reminders/reminders_view.dart';
import 'medicine_controller.dart';

/// Shows one medicine. Reads it by id from the controller so edits made in
/// the form appear immediately when the user comes back.
class MedicineDetailsView extends StatelessWidget {
  const MedicineDetailsView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<MedicineController>();
    final reminders = Get.find<ReminderController>();
    final id = (Get.arguments as Medicine).id;

    return Scaffold(
      appBar: const AppTopBar(title: 'Medicine Details'),
      body: Obx(() {
        final medicine = controller.byId(id);
        if (medicine == null) {
          return const EmptyView(
            icon: AppIcons.medicineOutline,
            title: 'Medicine not found',
            message: 'It may have been deleted.',
          );
        }
        final theme = Theme.of(context).textTheme;
        final list = reminders.forMedicine(medicine.id!);
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const IconBadge(icon: AppIcons.medicine, size: 56),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(medicine.name, style: theme.titleLarge),
                            Text('${medicine.dosage} · ${medicine.form}',
                                style: theme.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 28),
                  if (medicine.instructions != null)
                    InfoRow(
                        icon: AppIcons.info,
                        label: 'Instructions',
                        value: medicine.instructions!),
                  InfoRow(
                      icon: AppIcons.calendarOutline,
                      label: 'Start date',
                      value: Fmt.date(medicine.startDate)),
                  InfoRow(
                      icon: AppIcons.calendarOutline,
                      label: 'Duration',
                      value: TreatmentDuration.fromDates(
                              medicine.startDate, medicine.endDate)
                          .label),
                  InfoRow(
                      icon: AppIcons.calendarOutline,
                      label: 'End date',
                      value: medicine.endDate == null
                          ? 'No end date'
                          : Fmt.date(medicine.endDate!)),
                  if (medicine.notes != null)
                    InfoRow(
                        icon: AppIcons.bio,
                        label: 'Notes',
                        value: medicine.notes!),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SectionHeader(
              title: 'Reminders',
              actionLabel: 'Add',
              onAction: () => showReminderSheet(medicineId: medicine.id),
            ),
            if (list.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('No reminders for this medicine yet.',
                    style: TextStyle(color: AppColors.textSecondary)),
              )
            else
              for (final reminder in list)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: ReminderTile(reminder: reminder),
                ),
            const SizedBox(height: 20),
            AppButton(
              label: 'Edit Medicine',
              icon: AppIcons.edit,
              onPressed: () =>
                  Get.toNamed(Routes.medicineForm, arguments: medicine),
            ),
            const SizedBox(height: 12),
            AppButton(
              label: 'Delete Medicine',
              icon: AppIcons.delete,
              kind: AppButtonKind.danger,
              onPressed: () async {
                final ok = await confirmDialog(
                  title: 'Delete medicine?',
                  message:
                      'This also deletes its reminders. This cannot be undone.',
                  confirmLabel: 'Delete',
                  icon: AppIcons.delete,
                  destructive: true,
                );
                if (ok && await controller.remove(medicine.id!)) {
                  Get.back();
                  AppSnack.success('Medicine deleted.');
                }
              },
            ),
          ],
        );
      }),
    );
  }
}
