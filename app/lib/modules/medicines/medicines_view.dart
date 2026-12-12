import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../core/constants/app_icons.dart';
import '../../data/models/medicine.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_top_bar.dart';
import '../../widgets/state_views.dart';
import '../reminders/reminder_controller.dart';
import 'medicine_controller.dart';

class MedicinesView extends GetView<MedicineController> {
  const MedicinesView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppTopBar(
        title: 'My Medicines',
        showBack: false,
        actions: [
          IconButton(
            tooltip: 'Reminders',
            icon: const Icon(AppIcons.reminder, color: AppColors.primary),
            onPressed: () => Get.toNamed(Routes.reminders),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Get.toNamed(Routes.medicineForm),
        icon: const Icon(AppIcons.add),
        label: const Text('Add'),
      ),
      body: Obx(() => StatusBody(
            status: controller.status.value,
            error: controller.errorText.value,
            isEmpty: controller.items.isEmpty,
            onRetry: controller.load,
            empty: EmptyView(
              icon: AppIcons.medicineOutline,
              title: 'No medicines yet',
              message: 'Add your medicines to keep track of doses and reminders.',
              actionLabel: 'Add medicine',
              onAction: () => Get.toNamed(Routes.medicineForm),
            ),
            child: RefreshIndicator(
              onRefresh: () => controller.load(silent: true),
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
                itemCount: controller.items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, i) => MedicineCard(medicine: controller.items[i]),
              ),
            ),
          )),
    );
  }
}

class MedicineCard extends StatelessWidget {
  const MedicineCard({super.key, required this.medicine});

  final Medicine medicine;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final active = medicine.isActiveOn(DateTime.now());
    final reminders = Get.find<ReminderController>();
    return AppCard(
      onTap: () => Get.toNamed(Routes.medicineDetails, arguments: medicine),
      child: Row(
        children: [
          const IconBadge(icon: AppIcons.medicine, size: 48),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(medicine.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.titleMedium),
                const SizedBox(height: 2),
                Text('${medicine.dosage} · ${medicine.form}',
                    style: theme.bodySmall),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _Pill(
                      text: active ? 'Active' : 'Not active',
                      color: active ? AppColors.success : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Obx(() {
                      final count =
                          reminders.forMedicine(medicine.id!).length;
                      return count == 0
                          ? const SizedBox.shrink()
                          : _Pill(
                              text: '$count reminder${count == 1 ? '' : 's'}',
                              color: AppColors.primary,
                            );
                    }),
                  ],
                ),
              ],
            ),
          ),
          const Icon(AppIcons.chevron, color: AppColors.textSecondary),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(text,
          style: TextStyle(
              color: color, fontSize: 11.5, fontWeight: FontWeight.w700)),
    );
  }
}
