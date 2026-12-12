import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/treatment_duration.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/form_fields.dart';

/// "How long will you take it?" - unit chips plus an amount, with a live
/// preview of the end date. Reports every change through [onChanged].
class DurationPicker extends StatefulWidget {
  const DurationPicker({
    super.key,
    required this.initial,
    required this.startDate,
    required this.onChanged,
  });

  final TreatmentDuration initial;
  final DateTime? startDate;
  final ValueChanged<TreatmentDuration> onChanged;

  @override
  State<DurationPicker> createState() => _DurationPickerState();
}

class _DurationPickerState extends State<DurationPicker> {
  late DurationUnit _unit = widget.initial.unit;
  late final _amount = TextEditingController(
    text: widget.initial.isOngoing ? '' : '${widget.initial.amount}',
  );

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  TreatmentDuration get _current => _unit == DurationUnit.ongoing
      ? const TreatmentDuration.ongoing()
      : TreatmentDuration(_unit, int.tryParse(_amount.text) ?? 0);

  void _report() {
    setState(() {});
    widget.onChanged(_current);
  }

  void _selectUnit(DurationUnit unit) {
    _unit = unit;
    if (unit != DurationUnit.ongoing && _amount.text.isEmpty) _amount.text = '1';
    _report();
  }

  String? _validateAmount(String? value) {
    final n = int.tryParse(value ?? '');
    if (n == null || n < 1) return 'Enter a number';
    if (n > _unit.maxAmount) return 'Maximum is ${_unit.maxAmount}';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final start = widget.startDate;
    final end = start == null ? null : _current.endDate(start);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OptionChips<DurationUnit>(
          label: 'How long will you take it?',
          options: DurationUnit.values,
          selected: _unit,
          labelOf: (u) => u.label,
          onSelected: _selectUnit,
        ),
        if (_unit != DurationUnit.ongoing) ...[
          const SizedBox(height: 12),
          AppTextField(
            controller: _amount,
            hint: 'Number of ${_unit.label.toLowerCase()}',
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            maxLength: 3,
            onChanged: (_) => _report(),
            validator: _validateAmount,
          ),
        ],
        const SizedBox(height: 4),
        Text(
          end == null
              ? 'No end date - until you stop it.'
              : 'Ends on ${Fmt.date(end)}',
          style: theme.bodySmall?.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
