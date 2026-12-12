import 'package:flutter_test/flutter_test.dart';
import 'package:meditrack/core/errors/app_exception.dart';
import 'package:meditrack/data/models/appointment.dart';
import 'package:meditrack/data/models/medicine.dart';
import 'package:meditrack/data/models/reminder.dart';
import 'support/memory_crud_repository.dart';

Medicine _medicine(String name, {DateTime? start, DateTime? end}) {
  final now = DateTime(2026, 1, 1);
  return Medicine(
    name: name,
    dosage: '500 mg',
    form: 'Tablet',
    startDate: start ?? DateTime(2026, 1, 1),
    endDate: end,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  group('MemoryCrudRepository', () {
    test('create assigns increasing ids and list returns items', () async {
      final repo = MemoryCrudRepository<Medicine>();
      final a = await repo.create(_medicine('A'));
      final b = await repo.create(_medicine('B'));
      expect(a.id, 1);
      expect(b.id, 2);
      expect((await repo.list()).length, 2);
    });

    test('update replaces; delete removes; missing id throws', () async {
      final repo = MemoryCrudRepository<Medicine>();
      final saved = await repo.create(_medicine('A'));
      await repo.update(saved.withId(saved.id!));
      await repo.delete(saved.id!);
      expect(await repo.list(), isEmpty);
      expect(() => repo.delete(99), throwsA(isA<NotFoundException>()));
      expect(() => repo.get(99), throwsA(isA<NotFoundException>()));
    });

    test('clear empties the repository', () async {
      final repo = MemoryCrudRepository<Medicine>();
      await repo.create(_medicine('A'));
      repo.clear();
      expect(await repo.list(), isEmpty);
    });
  });

  group('Medicine', () {
    test('isActiveOn respects start and end dates', () {
      final m = _medicine('A',
          start: DateTime(2026, 3, 10), end: DateTime(2026, 3, 20));
      expect(m.isActiveOn(DateTime(2026, 3, 9)), isFalse);
      expect(m.isActiveOn(DateTime(2026, 3, 10)), isTrue);
      expect(m.isActiveOn(DateTime(2026, 3, 20)), isTrue);
      expect(m.isActiveOn(DateTime(2026, 3, 21)), isFalse);
    });

    test('toJson uses snake_case keys and date-only strings', () {
      final json = _medicine('A', end: DateTime(2026, 2, 1)).toJson();
      expect(json['start_date'], '2026-01-01');
      expect(json['end_date'], '2026-02-01');
      expect(json.containsKey('id'), isFalse);
    });

    test('fromJson round-trips server data', () {
      final m = Medicine.fromJson({
        'id': 7,
        'name': 'X',
        'dosage': '1',
        'form': 'Syrup',
        'start_date': '2026-05-01',
        'created_at': '2026-05-01T00:00:00.000Z',
        'updated_at': '2026-05-01T00:00:00.000Z',
      });
      expect(m.id, 7);
      expect(m.endDate, isNull);
    });
  });

  group('Reminder / Appointment', () {
    test('Reminder.isEveryDay', () {
      expect(
        const Reminder(medicineId: 1, time: '08:00', days: [1, 2, 3, 4, 5, 6, 7])
            .isEveryDay,
        isTrue,
      );
      expect(
        const Reminder(medicineId: 1, time: '08:00', days: [1, 3]).isEveryDay,
        isFalse,
      );
    });

    test('Appointment.isUpcoming only for future planned visits', () {
      final now = DateTime(2026, 6, 1, 12);
      Appointment make(DateTime at, String status) => Appointment(
            doctorName: 'Dr',
            scheduledAt: at,
            status: status,
            createdAt: now,
            updatedAt: now,
          );
      expect(make(DateTime(2026, 6, 2), Appointment.upcoming).isUpcoming(now), isTrue);
      expect(make(DateTime(2026, 5, 30), Appointment.upcoming).isUpcoming(now), isFalse);
      expect(make(DateTime(2026, 6, 2), Appointment.cancelled).isUpcoming(now), isFalse);
    });
  });
}
