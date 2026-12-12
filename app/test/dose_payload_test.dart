import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meditrack/core/utils/dose_payload.dart';
import 'package:meditrack/core/utils/image_mime.dart';
import 'package:meditrack/core/utils/reminder_plan.dart';
import 'package:meditrack/data/models/appointment.dart';
import 'package:meditrack/data/models/medicine.dart';
import 'package:meditrack/data/models/reminder.dart';

void main() {
  group('DosePayload', () {
    test('round-trips and ignores foreign text', () {
      const p = DosePayload(kind: 'f', medicineId: 7, time: '08:00', date: '2026-11-30', logId: 3);
      final back = DosePayload.decode(p.encode())!;
      expect(back.isFollowUp, isTrue);
      expect(back.medicineId, 7);
      expect(back.date, '2026-11-30');
      expect(back.logId, 3);
      expect(DosePayload.decode(null), isNull);
      expect(DosePayload.decode('hello'), isNull);
      expect(DosePayload.decode('{"t":"other"}'), isNull);
    });

    test('weekly alarms use the latest occurrence of the dose time', () {
      const p = DosePayload(kind: 'm', medicineId: 1, time: '20:00');
      expect(p.dateKey(DateTime(2026, 11, 30, 20, 5)), '2026-11-30');
      expect(p.dateKey(DateTime(2026, 11, 30, 7)), '2026-11-29');
      const dated = DosePayload(kind: 'm', medicineId: 1, time: '20:00', date: '2026-11-01');
      expect(dated.dateKey(DateTime(2026, 11, 30)), '2026-11-01');
    });
  });

  group('ReminderPlan with actions and appointments', () {
    final now = DateTime(2026, 11, 28, 10);
    final med = Medicine(
      id: 1,
      name: 'Panadol',
      dosage: '500mg',
      form: 'Tablet',
      createdAt: DateTime(2026, 11, 1),
      updatedAt: DateTime(2026, 11, 1),
      startDate: DateTime(2026, 11, 1),
    );

    test('dose alarms carry a payload and action buttons', () {
      final plan = ReminderPlan.build(
        medicines: [med],
        reminders: const [Reminder(id: 5, medicineId: 1, time: '13:00', days: [1])],
        now: now,
      );
      final main = plan.firstWhere((a) => a.weekly);
      expect(main.doseActions, isTrue);
      expect(DosePayload.decode(main.payload)!.kind, 'm');
      final follow = plan.where((a) => !a.weekly).toList();
      expect(follow, isEmpty); // Monday is not today or tomorrow
    });

    Appointment appt(DateTime at, {String status = Appointment.upcoming}) => Appointment(
          id: 4,
          doctorName: 'Dr Ali',
          location: 'City Clinic',
          scheduledAt: at,
          status: status,
          createdAt: now,
          updatedAt: now,
        );

    test('appointment gets a day-before and an hour-before reminder', () {
      final alarms = ReminderPlan.appointmentAlarms([appt(DateTime(2026, 12, 1, 15))], now);
      expect(alarms, hasLength(2));
      expect(alarms.map((a) => a.at), [DateTime(2026, 11, 30, 15), DateTime(2026, 12, 1, 14)]);
      expect(alarms.first.body, contains('City Clinic'));
      expect(alarms.every((a) => !a.doseActions), isTrue);
    });

    test('past, completed and soon appointments only get what is still ahead', () {
      expect(ReminderPlan.appointmentAlarms([appt(DateTime(2026, 11, 20))], now), isEmpty);
      expect(ReminderPlan.appointmentAlarms([appt(DateTime(2026, 12, 1), status: Appointment.completed)], now), isEmpty);
      // 11:30 today: the 24 h reminder is in the past, the 1 h one (10:30) is not.
      final soon = ReminderPlan.appointmentAlarms([appt(DateTime(2026, 11, 28, 11, 30))], now);
      expect(soon, hasLength(1));
    });
  });

  group('sniffImageMime', () {
    test('recognises real image signatures only', () {
      expect(sniffImageMime(Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0, 0])), 'image/jpeg');
      expect(sniffImageMime(Uint8List.fromList([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0])), 'image/png');
      final webp = Uint8List.fromList([...'RIFF'.codeUnits, 0, 0, 0, 0, ...'WEBP'.codeUnits, 0]);
      expect(sniffImageMime(webp), 'image/webp');
      expect(sniffImageMime(Uint8List.fromList('hello world!!'.codeUnits)), isNull);
    });
  });
}
