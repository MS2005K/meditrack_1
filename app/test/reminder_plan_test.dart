import 'package:flutter_test/flutter_test.dart';
import 'package:meditrack/core/utils/reminder_plan.dart';
import 'package:meditrack/data/models/medicine.dart';
import 'package:meditrack/data/models/reminder.dart';

void main() {
  // Saturday 28 Nov 2026, 10:00
  final now = DateTime(2026, 11, 28, 10);

  Medicine med({DateTime? end}) => Medicine(
        id: 1,
        name: 'Panadol',
        dosage: '500mg',
        form: 'Tablet',
        createdAt: DateTime(2026, 11, 1),
        updatedAt: DateTime(2026, 11, 1),
        startDate: DateTime(2026, 11, 1),
        endDate: end,
      );

  test('ongoing medicine gets one weekly alarm per weekday', () {
    final plan = ReminderPlan.build(
      medicines: [med()],
      reminders: const [Reminder(id: 5, medicineId: 1, time: '13:00', days: [1, 5])],
      now: now,
    );
    expect(plan, hasLength(2));
    expect(plan.every((a) => a.weekly), isTrue);
    expect(plan.map((a) => a.at.weekday).toSet(), {1, 5});
    expect(plan.every((a) => a.at.isAfter(now) && a.at.hour == 13), isTrue);
  });

  test('medicine with an end date schedules one-offs only until that date', () {
    final plan = ReminderPlan.build(
      medicines: [med(end: DateTime(2026, 12, 12))],
      reminders: const [Reminder(id: 5, medicineId: 1, time: '09:00', days: [1])],
      now: now,
    );
    // Mondays: 30 Nov, 7 Dec
    expect(plan, hasLength(2));
    expect(plan.every((a) => !a.weekly && !a.at.isAfter(DateTime(2026, 12, 12, 23, 59, 59))), isTrue);
  });

  test('disabled reminders and unknown medicines are skipped', () {
    final plan = ReminderPlan.build(
      medicines: [med()],
      reminders: const [
        Reminder(id: 1, medicineId: 1, time: '08:00', days: [1], enabled: false),
        Reminder(id: 2, medicineId: 99, time: '08:00', days: [1]),
      ],
      now: now,
    );
    expect(plan, isEmpty);
  });

  test('alarm ids are unique', () {
    final plan = ReminderPlan.build(
      medicines: [med()],
      reminders: const [
        Reminder(id: 1, medicineId: 1, time: '08:00', days: [1, 2, 3, 4, 5, 6, 7]),
        Reminder(id: 2, medicineId: 1, time: '20:00', days: [1, 2, 3, 4, 5, 6, 7]),
      ],
      now: now,
    );
    expect(plan.map((a) => a.id).toSet(), hasLength(plan.length));
  });

  group('missed-dose follow-ups', () {
    // Sunday 29 Nov 2026 is ISO weekday 7; now = Sat 28 Nov 10:00.
    const daily = Reminder(id: 5, medicineId: 1, time: '20:00', days: [1, 2, 3, 4, 5, 6, 7]);

    List<PlannedAlarm> followUps(Set<String> done) => ReminderPlan.build(
          medicines: [med()],
          reminders: const [daily],
          now: now,
          doneSlots: done,
        ).where((a) => !a.weekly && a.title.startsWith('Did you take')).toList();

    test('unmarked doses get two follow-ups today and two tomorrow', () {
      final plan = followUps({});
      expect(plan, hasLength(4));
      expect(plan.first.at, DateTime(2026, 11, 28, 20, 15));
      expect(plan[1].at, DateTime(2026, 11, 28, 20, 45));
    });

    test("a dose marked taken today drops that day's follow-ups only", () {
      final done = {ReminderPlan.slotKey(1, DateTime(2026, 11, 28), '20:00')};
      final plan = followUps(done);
      expect(plan, hasLength(2));
      expect(plan.every((a) => a.at.day == 29), isTrue);
    });

    test('follow-ups in the past are not scheduled', () {
      final late = ReminderPlan.build(
        medicines: [med()],
        reminders: const [daily],
        now: DateTime(2026, 11, 28, 20, 30),
        doneSlots: const {},
      ).where((a) => a.title.startsWith('Did you take')).toList();
      // 20:15 has passed; 20:45 today plus two for tomorrow remain.
      expect(late, hasLength(3));
    });

    test('no follow-ups after the course has ended', () {
      final plan = ReminderPlan.build(
        medicines: [med(end: DateTime(2026, 11, 27))],
        reminders: const [daily],
        now: now,
      ).where((a) => a.title.startsWith('Did you take'));
      expect(plan, isEmpty);
    });
  });
}
