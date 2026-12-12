import 'package:flutter/material.dart';

import '../app/theme/app_colors.dart';
import '../core/constants/app_icons.dart';
import '../core/utils/formatters.dart';

/// Tap-to-pick date field (validated through FormField).
class DatePickerField extends FormField<DateTime> {
  DatePickerField({
    super.key,
    required String label,
    required String hint,
    required ValueChanged<DateTime?> onChanged,
    DateTime? value,
    DateTime? firstDate,
    DateTime? lastDate,
    bool clearable = false,
    super.validator,
  }) : super(
          initialValue: value,
          builder: (state) {
            final context = state.context;
            return _PickerShell(
              label: label,
              hint: hint,
              icon: AppIcons.calendarOutline,
              text: state.value == null ? null : Fmt.date(state.value!),
              errorText: state.errorText,
              onClear: clearable && state.value != null
                  ? () {
                      state.didChange(null);
                      onChanged(null);
                    }
                  : null,
              onTap: () async {
                final now = DateTime.now();
                final picked = await showDatePicker(
                  context: context,
                  initialDate: state.value ?? now,
                  firstDate: firstDate ?? DateTime(now.year - 30),
                  lastDate: lastDate ?? DateTime(now.year + 10),
                );
                if (picked != null) {
                  state.didChange(picked);
                  onChanged(picked);
                }
              },
            );
          },
        );
}

/// Tap-to-pick time field (validated through FormField).
class TimePickerField extends FormField<TimeOfDay> {
  TimePickerField({
    super.key,
    required String label,
    required String hint,
    required ValueChanged<TimeOfDay?> onChanged,
    TimeOfDay? value,
    super.validator,
  }) : super(
          initialValue: value,
          builder: (state) {
            final context = state.context;
            return _PickerShell(
              label: label,
              hint: hint,
              icon: AppIcons.time,
              text:
                  state.value == null ? null : Fmt.time(context, state.value!),
              errorText: state.errorText,
              onTap: () async {
                final picked = await showTimePicker(
                  context: context,
                  initialTime: state.value ?? TimeOfDay.now(),
                );
                if (picked != null) {
                  state.didChange(picked);
                  onChanged(picked);
                }
              },
            );
          },
        );
}

class _PickerShell extends StatelessWidget {
  const _PickerShell({
    required this.label,
    required this.hint,
    required this.icon,
    required this.text,
    required this.onTap,
    this.errorText,
    this.onClear,
  });

  final String label;
  final String hint;
  final IconData icon;
  final String? text;
  final String? errorText;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.titleSmall),
        const SizedBox(height: 8),
        InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: InputDecorator(
            decoration: InputDecoration(
              prefixIcon: Icon(icon, size: 22),
              errorText: errorText,
              suffixIcon: onClear == null
                  ? null
                  : IconButton(
                      tooltip: 'Clear',
                      icon: const Icon(AppIcons.clear, size: 20),
                      onPressed: onClear,
                    ),
            ),
            child: Text(
              text ?? hint,
              style: theme.bodyLarge?.copyWith(
                color: text == null
                    ? AppColors.textSecondary
                    : AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Single-select chips, e.g. medicine form or record type.
class OptionChips<T> extends StatelessWidget {
  const OptionChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    required this.labelOf,
    this.label,
  });

  final List<T> options;
  final T? selected;
  final ValueChanged<T> onSelected;
  final String Function(T) labelOf;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(label!, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option in options)
              ChoiceChip(
                label: Text(labelOf(option)),
                selected: option == selected,
                onSelected: (_) => onSelected(option),
              ),
          ],
        ),
      ],
    );
  }
}
