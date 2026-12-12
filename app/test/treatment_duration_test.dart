import 'package:flutter_test/flutter_test.dart';
import 'package:meditrack/core/utils/treatment_duration.dart';

void main() {
  DateTime d(int y, int m, int day) => DateTime(y, m, day);

  group('endDate (start day counts as day 1)', () {
    test('days', () {
      expect(const TreatmentDuration(DurationUnit.days, 7).endDate(d(2026, 1, 1)),
          d(2026, 1, 7));
    });
    test('weeks', () {
      expect(const TreatmentDuration(DurationUnit.weeks, 2).endDate(d(2026, 1, 1)),
          d(2026, 1, 14));
    });
    test('months clamp to month end', () {
      expect(const TreatmentDuration(DurationUnit.months, 1).endDate(d(2026, 1, 31)),
          d(2026, 2, 27));
      expect(const TreatmentDuration(DurationUnit.months, 1).endDate(d(2026, 1, 1)),
          d(2026, 1, 31));
    });
    test('years, incl. leap day', () {
      expect(const TreatmentDuration(DurationUnit.years, 1).endDate(d(2026, 3, 5)),
          d(2027, 3, 4));
      expect(const TreatmentDuration(DurationUnit.months, 12).endDate(d(2024, 2, 29)),
          d(2025, 2, 27));
    });
    test('ongoing and invalid amounts have no end', () {
      expect(const TreatmentDuration.ongoing().endDate(d(2026, 1, 1)), isNull);
      expect(const TreatmentDuration(DurationUnit.days, 0).endDate(d(2026, 1, 1)),
          isNull);
    });
  });

  group('fromDates (reverse)', () {
    test('null end is ongoing', () {
      expect(TreatmentDuration.fromDates(d(2026, 1, 1), null).isOngoing, isTrue);
    });
    test('picks the friendliest unit', () {
      TreatmentDuration r(DateTime a, DateTime b) => TreatmentDuration.fromDates(a, b);
      expect(r(d(2026, 1, 1), d(2026, 1, 7)).label, '1 week');
      expect(r(d(2026, 1, 1), d(2026, 1, 31)).label, '1 month');
      expect(r(d(2026, 3, 5), d(2027, 3, 4)).label, '1 year');
      expect(r(d(2026, 1, 1), d(2026, 1, 10)).label, '10 days');
      expect(r(d(2026, 1, 1), d(2026, 1, 1)).label, '1 day');
    });
    test('round-trips', () {
      final start = d(2026, 5, 17);
      for (final duration in const [
        TreatmentDuration(DurationUnit.weeks, 3),
        TreatmentDuration(DurationUnit.months, 6),
        TreatmentDuration(DurationUnit.years, 2),
      ]) {
        final back = TreatmentDuration.fromDates(start, duration.endDate(start));
        expect(back.endDate(start), duration.endDate(start));
      }
    });
  });

  test('labels', () {
    expect(const TreatmentDuration(DurationUnit.months, 3).label, '3 months');
    expect(const TreatmentDuration.ongoing().label, 'Ongoing');
  });
}
