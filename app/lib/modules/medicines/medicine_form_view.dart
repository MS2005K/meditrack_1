import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_icons.dart';
import '../../core/utils/text_utils.dart';
import '../../core/utils/treatment_duration.dart';
import '../../core/utils/validators.dart';
import '../../data/models/medicine.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_snack.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/app_top_bar.dart';
import '../../widgets/form_fields.dart';
import '../reminders/reminder_controller.dart';
import 'duration_picker.dart';
import 'medicine_controller.dart';
import 'schedule_editor.dart';

/// Add (no argument) or edit (Medicine argument) form.
class MedicineFormView extends StatefulWidget {
  const MedicineFormView({super.key});

  @override
  State<MedicineFormView> createState() => _MedicineFormViewState();
}

class _MedicineFormViewState extends State<MedicineFormView> {
  final _controller = Get.find<MedicineController>();
  final Medicine? _editing = Get.arguments as Medicine?;
  final _formKey = GlobalKey<FormState>();

  late final _name = TextEditingController(text: _editing?.name);
  late final _dosage = TextEditingController(text: _editing?.dosage);
  late final _instructions = TextEditingController(text: _editing?.instructions);
  late final _notes = TextEditingController(text: _editing?.notes);
  late String _form = _editing?.form ?? Medicine.forms.first;
  late DateTime? _start = _editing?.startDate ?? DateTime.now();
  late TreatmentDuration _duration = TreatmentDuration.fromDates(
    _start ?? DateTime.now(),
    _editing?.endDate,
  );
  late final ScheduleDraft _schedule = _initialSchedule();

  ScheduleDraft _initialSchedule() {
    final id = _editing?.id;
    if (id == null) return ScheduleDraft();
    final existing = Get.find<ReminderController>().forMedicine(id);
    if (existing.isEmpty) return ScheduleDraft();
    return ScheduleDraft(
      times: existing.map((r) => r.time),
      days: existing.expand((r) => r.days),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _dosage.dispose();
    _instructions.dispose();
    _notes.dispose();
    super.dispose();
  }

  /// True for the whole save (medicine + reminders) so a second tap cannot
  /// create a duplicate while the reminders are still being written.
  final _busy = false.obs;

  Future<void> _save() async {
    if (_busy.value) return;
    if (!_formKey.currentState!.validate()) return;
    if (_schedule.days.isEmpty) {
      AppSnack.error('Select at least one day.');
      return;
    }
    _busy.value = true;
    try {
      await _saveInner();
    } finally {
      _busy.value = false;
    }
  }

  Future<void> _saveInner() async {
    final now = DateTime.now();
    final start = _start!;
    final saved = await _controller.saveItem(Medicine(
      id: _editing?.id,
      name: _name.text.trim(),
      dosage: _dosage.text.trim(),
      form: _form,
      instructions: _instructions.text.nullIfBlank,
      startDate: start,
      endDate: _duration.endDate(start),
      notes: _notes.text.nullIfBlank,
      createdAt: _editing?.createdAt ?? now,
      updatedAt: now,
    ));
    if (saved == null) return;

    // New medicine, or the user changed the schedule: rewrite its reminders.
    var remindersOk = true;
    if (_editing == null || _schedule.touched) {
      remindersOk = await Get.find<ReminderController>().replaceSchedule(
        medicineId: saved.id!,
        times: _schedule.sortedTimes,
        days: _schedule.sortedDays,
      );
    }
    // Close the form first: Get.back() would also dismiss a snackbar shown
    // before it, which is why users saw no "added" message.
    Get.back();
    if (remindersOk) {
      AppSnack.success(_editing == null ? 'Medicine added.' : 'Medicine updated.');
    } else {
      AppSnack.error('Medicine saved, but its reminders could not be saved. '
          'Open the medicine to add them again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppTopBar(title: _editing == null ? 'Add Medicine' : 'Edit Medicine'),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                AppTextField(
                  controller: _name,
                  label: 'Medicine name',
                  hint: 'e.g. Paracetamol',
                  icon: AppIcons.medicineOutline,
                  textCapitalization: TextCapitalization.words,
                  maxLength: 100,
                  validator: (v) => Validators.required(v, 'Medicine name'),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _dosage,
                  label: 'Dosage',
                  hint: 'e.g. 500 mg, 1 tablet',
                  icon: AppIcons.bio,
                  maxLength: 50,
                  validator: (v) => Validators.required(v, 'Dosage'),
                ),
                const SizedBox(height: 16),
                OptionChips<String>(
                  label: 'Form',
                  options: Medicine.forms,
                  selected: _form,
                  labelOf: (f) => f,
                  onSelected: (f) => setState(() => _form = f),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _instructions,
                  label: 'Instructions (optional)',
                  hint: 'e.g. After meals',
                  icon: AppIcons.info,
                  maxLength: 255,
                ),
                const SizedBox(height: 16),
                DatePickerField(
                  label: 'Start date',
                  hint: 'Select start date',
                  value: _start,
                  onChanged: (d) => setState(() => _start = d),
                  validator: (v) => v == null ? 'Select a start date' : null,
                ),
                const SizedBox(height: 16),
                DurationPicker(
                  initial: _duration,
                  startDate: _start,
                  onChanged: (d) => _duration = d,
                ),
                const SizedBox(height: 20),
                ScheduleEditor(draft: _schedule, requireTime: _editing == null),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _notes,
                  label: 'Notes (optional)',
                  hint: 'Anything else to remember',
                  maxLines: 3,
                  maxLength: 500,
                  textInputAction: TextInputAction.newline,
                ),
                const SizedBox(height: 24),
                Obx(() => AppButton(
                      label: _editing == null ? 'Save Medicine' : 'Save Changes',
                      isLoading: _busy.value || _controller.isSaving.value,
                      onPressed: _save,
                    )),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
