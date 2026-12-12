import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_icons.dart';
import '../../core/services/maps_launcher.dart';
import '../../core/utils/text_utils.dart';
import '../../core/utils/validators.dart';
import '../../data/models/appointment.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_dialogs.dart';
import '../../widgets/app_snack.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/app_top_bar.dart';
import '../../widgets/form_fields.dart';
import 'appointment_controller.dart';

/// Add (no argument) or edit (Appointment argument) form.
class AppointmentFormView extends StatefulWidget {
  const AppointmentFormView({super.key});

  @override
  State<AppointmentFormView> createState() => _AppointmentFormViewState();
}

class _AppointmentFormViewState extends State<AppointmentFormView> {
  final _controller = Get.find<AppointmentController>();
  final Appointment? _editing = Get.arguments as Appointment?;
  final _formKey = GlobalKey<FormState>();

  late final _doctor = TextEditingController(text: _editing?.doctorName);
  late final _specialty = TextEditingController(text: _editing?.specialty);
  late final _location = TextEditingController(text: _editing?.location);
  late final _notes = TextEditingController(text: _editing?.notes);
  late DateTime? _date = _editing?.scheduledAt;
  late TimeOfDay? _time =
      _editing == null ? null : TimeOfDay.fromDateTime(_editing.scheduledAt);
  late String _status = _editing?.status ?? Appointment.upcoming;

  @override
  void dispose() {
    _doctor.dispose();
    _specialty.dispose();
    _location.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final now = DateTime.now();
    final ok = await _controller.save(Appointment(
      id: _editing?.id,
      doctorName: _doctor.text.trim(),
      specialty: _specialty.text.nullIfBlank,
      location: _location.text.trim(),
      scheduledAt: DateTime(_date!.year, _date!.month, _date!.day, _time!.hour,
          _time!.minute),
      notes: _notes.text.nullIfBlank,
      status: _status,
      createdAt: _editing?.createdAt ?? now,
      updatedAt: now,
    ));
    if (ok) {
      Get.back();
      AppSnack.success(
          _editing == null ? 'Appointment added.' : 'Appointment updated.');
    }
  }

  Future<void> _delete() async {
    final ok = await confirmDialog(
      title: 'Delete appointment?',
      message: 'This cannot be undone.',
      confirmLabel: 'Delete',
      icon: AppIcons.delete,
      destructive: true,
    );
    if (ok && await _controller.remove(_editing!.id!)) {
      Get.back();
      AppSnack.success('Appointment deleted.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Scaffold(
      appBar: AppTopBar(
        title: _editing == null ? 'Add Appointment' : 'Edit Appointment',
        actions: [
          if (_editing != null)
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(AppIcons.delete),
              onPressed: _delete,
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                AppTextField(
                  controller: _doctor,
                  label: 'Doctor / clinic',
                  hint: 'e.g. Dr. Ayesha Malik',
                  icon: AppIcons.doctor,
                  textCapitalization: TextCapitalization.words,
                  maxLength: 100,
                  validator: (v) => Validators.required(v, 'Doctor name'),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _specialty,
                  label: 'Specialty (optional)',
                  hint: 'e.g. Cardiologist',
                  icon: AppIcons.bio,
                  textCapitalization: TextCapitalization.words,
                  maxLength: 100,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _location,
                  label: 'Location',
                  hint: 'Hospital or clinic address',
                  icon: AppIcons.location,
                  maxLength: 150,
                  validator: (v) => Validators.required(v, 'Location'),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    icon: const Icon(AppIcons.directions, size: 16),
                    label: const Text('Open in Google Maps'),
                    onPressed: () async {
                      final text = _location.text.trim();
                      if (text.isEmpty) {
                        AppSnack.info('Enter the location first.');
                      } else if (!await MapsLauncher.show(text)) {
                        AppSnack.error('No maps app found.');
                      }
                    },
                  ),
                ),
                const SizedBox(height: 16),
                DatePickerField(
                  label: 'Date',
                  hint: 'Select date',
                  value: _date,
                  firstDate: DateTime(now.year - 1),
                  lastDate: DateTime(now.year + 5),
                  onChanged: (d) => _date = d,
                  validator: (v) => v == null ? 'Select a date' : null,
                ),
                const SizedBox(height: 16),
                TimePickerField(
                  label: 'Time',
                  hint: 'Select time',
                  value: _time,
                  onChanged: (t) => _time = t,
                  validator: (v) => v == null ? 'Select a time' : null,
                ),
                if (_editing != null) ...[
                  const SizedBox(height: 16),
                  OptionChips<String>(
                    label: 'Status',
                    options: Appointment.statuses,
                    selected: _status,
                    labelOf: (s) => s[0].toUpperCase() + s.substring(1),
                    onSelected: (s) => setState(() => _status = s),
                  ),
                ],
                const SizedBox(height: 16),
                AppTextField(
                  controller: _notes,
                  label: 'Notes (optional)',
                  hint: 'Questions to ask, documents to bring...',
                  maxLines: 3,
                  maxLength: 500,
                  textInputAction: TextInputAction.newline,
                ),
                const SizedBox(height: 24),
                Obx(() => AppButton(
                      label: _editing == null ? 'Save Appointment' : 'Save Changes',
                      isLoading: _controller.isSaving.value,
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
