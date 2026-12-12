/// How long a medicine is taken. The database stores only the end date, so
/// this class converts between "2 weeks" and an end date (and back).
enum DurationUnit {
  ongoing('Ongoing'),
  days('Days'),
  weeks('Weeks'),
  months('Months'),
  years('Years');

  const DurationUnit(this.label);
  final String label;

  /// Largest amount offered in the form for this unit.
  int get maxAmount => switch (this) {
        DurationUnit.ongoing => 0,
        DurationUnit.days => 999,
        DurationUnit.weeks => 520,
        DurationUnit.months => 120,
        DurationUnit.years => 50,
      };
}

class TreatmentDuration {
  const TreatmentDuration(this.unit, this.amount);
  const TreatmentDuration.ongoing()
      : unit = DurationUnit.ongoing,
        amount = 0;

  final DurationUnit unit;
  final int amount;

  bool get isOngoing => unit == DurationUnit.ongoing;

  /// "Ongoing", "1 week", "3 months" ...
  String get label {
    if (isOngoing) return 'Ongoing';
    final name = unit.label.toLowerCase();
    return '$amount ${amount == 1 ? name.substring(0, name.length - 1) : name}';
  }

  /// Last day of the course, counting the start day (7 days from Jan 1 ends
  /// Jan 7). Null when ongoing.
  DateTime? endDate(DateTime start) {
    if (isOngoing || amount < 1) return null;
    final day = _dateOnly(start);
    switch (unit) {
      case DurationUnit.ongoing:
        return null;
      case DurationUnit.days:
        return DateTime(day.year, day.month, day.day + amount - 1);
      case DurationUnit.weeks:
        return DateTime(day.year, day.month, day.day + amount * 7 - 1);
      case DurationUnit.months:
        final next = _addMonths(day, amount);
        return DateTime(next.year, next.month, next.day - 1);
      case DurationUnit.years:
        final next = _addMonths(day, amount * 12);
        return DateTime(next.year, next.month, next.day - 1);
    }
  }

  /// Best human-friendly description of an existing start/end pair.
  factory TreatmentDuration.fromDates(DateTime start, DateTime? end) {
    if (end == null) return const TreatmentDuration.ongoing();
    final first = _dateOnly(start);
    final last = _dateOnly(end);
    for (final unit in const [
      DurationUnit.years,
      DurationUnit.months,
      DurationUnit.weeks,
    ]) {
      for (var n = 1; n <= unit.maxAmount; n++) {
        if (TreatmentDuration(unit, n).endDate(first) == last) {
          return TreatmentDuration(unit, n);
        }
      }
    }
    final days = DateTime.utc(last.year, last.month, last.day)
            .difference(DateTime.utc(first.year, first.month, first.day))
            .inDays +
        1;
    return TreatmentDuration(DurationUnit.days, days < 1 ? 1 : days);
  }

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Adds calendar months, clamping to the last day (Jan 31 + 1 month = Feb 28/29).
  static DateTime _addMonths(DateTime d, int months) {
    final total = d.month - 1 + months;
    final year = d.year + total ~/ 12;
    final month = total % 12 + 1;
    final lastDay = DateTime(year, month + 1, 0).day;
    return DateTime(year, month, d.day > lastDay ? lastDay : d.day);
  }
}
