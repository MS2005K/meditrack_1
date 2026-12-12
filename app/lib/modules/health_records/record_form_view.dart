import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_icons.dart';
import '../../core/utils/text_utils.dart';
import '../../core/utils/validators.dart';
import '../../data/models/health_record.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_snack.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/app_top_bar.dart';
import '../../widgets/form_fields.dart';
import 'record_controller.dart';
import 'record_photo_field.dart';

/// Add (no argument) or edit (HealthRecord argument) form.
class RecordFormView extends StatefulWidget {
  const RecordFormView({super.key});

  @override
  State<RecordFormView> createState() => _RecordFormViewState();
}

class _RecordFormViewState extends State<RecordFormView> {
  final _controller = Get.find<RecordController>();
  final HealthRecord? _editing = Get.arguments as HealthRecord?;
  final _formKey = GlobalKey<FormState>();

  late final _title = TextEditingController(text: _editing?.title);
  late final _provider = TextEditingController(text: _editing?.provider);
  late final _notes = TextEditingController(text: _editing?.notes);
  late String _type = _editing?.type ?? HealthRecord.types.first;
  late DateTime? _date = _editing?.recordDate ?? DateTime.now();
  final _photo = PhotoChoice();

  @override
  void dispose() {
    _title.dispose();
    _provider.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_controller.isSaving.value) return;
    if (!_formKey.currentState!.validate()) return;
    final keepsPhoto = _photo.bytes != null ||
        (_editing?.hasImage == true && !_photo.removed);
    if (_notes.text.trim().isEmpty && !keepsPhoto) {
      AppSnack.error('Add a photo or write the details in Notes.');
      return;
    }
    final now = DateTime.now();
    final ok = await _controller.saveWithPhoto(
      photo: _photo.bytes,
      mimeType: _photo.mime,
      removePhoto: _photo.removed,
      HealthRecord(
      id: _editing?.id,
      title: _title.text.trim(),
      type: _type,
      recordDate: _date!,
      provider: _provider.text.nullIfBlank,
      notes: _notes.text.nullIfBlank,
      hasImage: _editing?.hasImage ?? false,
      createdAt: _editing?.createdAt ?? now,
      updatedAt: now,
    ));
    if (ok) {
      Get.back();
      AppSnack.success(_editing == null ? 'Record added.' : 'Record updated.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Scaffold(
      appBar: AppTopBar(title: _editing == null ? 'Add Record' : 'Edit Record'),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                AppTextField(
                  controller: _title,
                  label: 'Title',
                  hint: 'e.g. Blood test results',
                  icon: AppIcons.records,
                  textCapitalization: TextCapitalization.sentences,
                  maxLength: 150,
                  validator: (v) => Validators.required(v, 'Title'),
                ),
                const SizedBox(height: 16),
                OptionChips<String>(
                  label: 'Type',
                  options: HealthRecord.types,
                  selected: _type,
                  labelOf: (t) => t,
                  onSelected: (t) => setState(() => _type = t),
                ),
                const SizedBox(height: 16),
                DatePickerField(
                  label: 'Record date',
                  hint: 'Select date',
                  value: _date,
                  lastDate: DateTime(now.year, now.month, now.day),
                  onChanged: (d) => _date = d,
                  validator: (v) => v == null ? 'Select a date' : null,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _provider,
                  label: 'Doctor / lab (optional)',
                  hint: 'Who issued it',
                  icon: AppIcons.doctor,
                  maxLength: 150,
                ),
                const SizedBox(height: 16),
                RecordPhotoField(choice: _photo, existing: _editing),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _notes,
                  label: 'Notes (needed if no photo)',
                  hint: 'Key results or details',
                  maxLines: 5,
                  maxLength: 2000,
                  textInputAction: TextInputAction.newline,
                ),
                const SizedBox(height: 24),
                Obx(() => AppButton(
                      label: _editing == null ? 'Save Record' : 'Save Changes',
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
