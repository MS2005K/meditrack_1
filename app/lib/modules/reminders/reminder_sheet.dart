import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/medicine.dart';
import '../../data/models/reminder.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_snack.dart';
import '../../widgets/form_fields.dart';
import '../medicines/medicine_controller.dart';
import 'reminder_controller.dart';

/// Opens the "add reminder" bottom sheet. Pass [medicineId] to lock the
/// medicine (from the medicine details screen).
Future<void> showReminderSheet({int? medicineId}) {
  return Get.bottomSheet<void>(
    ReminderSheet(medicineId: medicineId),
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
  );
}

class ReminderSheet extends StatefulWidget {
  const ReminderSheet({super.key, this.medicineId});

  final int? medicineId;

  @override
  State<ReminderSheet> createState() => _ReminderSheetState();
}

class _ReminderSheetState extends State<ReminderSheet> {
  final _reminders = Get.find<ReminderController>();
  final _medicines = Get.find<MedicineController>();
  final _formKey = GlobalKey<FormState>();

  late int? _medicineId = widget.medicineId;
  TimeOfDay? _time;
  final Set<int> _days = {1, 2, 3, 4, 5, 6, 7};

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_days.isEmpty) {
      AppSnack.error('Select at least one day.');
      return;
    }
    final ok = await _reminders.save(Reminder(
      medicineId: _medicineId!,
      time: Fmt.timeKey(_time!),
      days: _days.toList()..sort(),
    ));
    if (ok) {
      Get.back<void>();
      AppSnack.success('Reminder added.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('New Reminder', style: theme.titleLarge),
              const SizedBox(height: 16),
              if (widget.medicineId == null) ...[
                FormField<int>(
                  initialValue: _medicineId,
                  validator: (v) => v == null ? 'Choose a medicine' : null,
                  builder: (state) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Obx(() => OptionChips<Medicine>(
                            label: 'Medicine',
                            options: _medicines.items.toList(),
                            selected: _medicines.byId(state.value),
                            labelOf: (m) => m.name,
                            onSelected: (m) {
                              state.didChange(m.id);
                              setState(() => _medicineId = m.id);
                            },
                          )),
                      if (state.errorText != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6, left: 4),
                          child: Text(state.errorText!,
                              style: const TextStyle(
                                  color: AppColors.error, fontSize: 12.5)),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              TimePickerField(
                label: 'Time',
                hint: 'Select time',
                value: _time,
                onChanged: (t) => _time = t,
                validator: (v) => v == null ? 'Select a time' : null,
              ),
              const SizedBox(height: 16),
              Text('Repeat on', style: theme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < 7; i++)
                    FilterChip(
                      label: Text(Reminder.dayLabels[i]),
                      selected: _days.contains(i + 1),
                      showCheckmark: false,
                      selectedColor: AppColors.primaryLight,
                      onSelected: (on) => setState(
                        () => on ? _days.add(i + 1) : _days.remove(i + 1),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              Obx(() => AppButton(
                    label: 'Save Reminder',
                    isLoading: _reminders.isSaving.value,
                    onPressed: _save,
                  )),
            ],
          ),
        ),
      ),
    );
  }
}
