import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../core/constants/app_icons.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/reminder.dart';

/// Editable "when do I take it" state held by the medicine form.
class ScheduleDraft {
  ScheduleDraft({Iterable<String>? times, Iterable<int>? days})
      : times = {...?times},
        days = {...(days ?? const [1, 2, 3, 4, 5, 6, 7])};

  /// "HH:mm" values.
  final Set<String> times;

  /// ISO weekdays, 1 = Monday ... 7 = Sunday.
  final Set<int> days;

  /// True once the user changed anything (so untouched edits keep their
  /// existing reminders as they are).
  bool touched = false;

  List<String> get sortedTimes => times.toList()..sort();
  List<int> get sortedDays => days.toList()..sort();
}

/// Times-per-day chips (with quick presets) and a weekday selector.
class ScheduleEditor extends StatefulWidget {
  const ScheduleEditor({super.key, required this.draft, this.requireTime = false});

  final ScheduleDraft draft;

  /// Shows a validation error when no time has been added.
  final bool requireTime;

  @override
  State<ScheduleEditor> createState() => _ScheduleEditorState();
}

class _ScheduleEditorState extends State<ScheduleEditor> {
  static const _presets = {
    'Morning': '08:00',
    'Afternoon': '14:00',
    'Night': '21:00',
  };

  ScheduleDraft get _draft => widget.draft;

  void _change(VoidCallback update) {
    setState(() {
      update();
      _draft.touched = true;
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 8, minute: 0),
    );
    if (picked != null) _change(() => _draft.times.add(Fmt.timeKey(picked)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return FormField<bool>(
      validator: (_) => widget.requireTime && _draft.times.isEmpty
          ? 'Add at least one time to be reminded'
          : null,
      builder: (state) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('When will you take it?', style: theme.titleSmall),
          const SizedBox(height: 4),
          Text('Add every time of day. You get a reminder at each one.',
              style: theme.bodySmall),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final time in _draft.sortedTimes)
                InputChip(
                  avatar: const Icon(AppIcons.reminder,
                      size: 18, color: AppColors.primary),
                  label: Text(Fmt.time(context, Fmt.parseTimeKey(time))),
                  onDeleted: () => _change(() => _draft.times.remove(time)),
                ),
              ActionChip(
                avatar: const Icon(AppIcons.add, size: 18),
                label: const Text('Add time'),
                onPressed: _pickTime,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final preset in _presets.entries)
                ActionChip(
                  label: Text(preset.key),
                  onPressed: () => _change(() => _draft.times.add(preset.value)),
                ),
            ],
          ),
          if (state.hasError)
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 4),
              child: Text(state.errorText!,
                  style: const TextStyle(color: AppColors.error, fontSize: 12.5)),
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
                  selected: _draft.days.contains(i + 1),
                  showCheckmark: false,
                  selectedColor: AppColors.primaryLight,
                  onSelected: (on) => _change(
                    () => on ? _draft.days.add(i + 1) : _draft.days.remove(i + 1),
                  ),
                ),
            ],
          ),
          if (_draft.days.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 6, left: 4),
              child: Text('Select at least one day.',
                  style: TextStyle(color: AppColors.error, fontSize: 12.5)),
            ),
        ],
      ),
    );
  }
}
