import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:meditrack/core/services/prefs_service.dart';
import 'package:meditrack/data/models/appointment.dart';
import 'package:meditrack/data/models/health_record.dart';
import 'package:meditrack/data/models/medicine.dart';
import 'package:meditrack/data/models/reminder.dart';
import 'support/memory_crud_repository.dart';
import 'package:meditrack/modules/appointments/appointment_controller.dart';
import 'package:meditrack/modules/authentication/auth_controller.dart';
import 'package:meditrack/modules/dashboard/home_controller.dart';
import 'package:meditrack/modules/health_records/record_controller.dart';
import 'package:meditrack/modules/medicines/medicine_controller.dart';
import 'package:meditrack/modules/reminders/reminder_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_auth_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MedicineController medicines;
  late ReminderController reminders;
  late HomeController home;

  final now = DateTime.now();
  final today = now.weekday; // ISO: Monday = 1
  final otherDay = today == 7 ? 1 : today + 1;

  setUp(() async {
    Get.testMode = true;
    Get.reset();
    SharedPreferences.setMockInitialValues({});
    final prefs = await PrefsService.init();
    final auth = Get.put(AuthController(FakeAuthService(), prefs));
    await auth.signUp(name: 'Ali Ahmed', email: 'ali@example.com', password: 'abcd1234');
    medicines = Get.put(MedicineController(MemoryCrudRepository<Medicine>()));
    reminders = Get.put(ReminderController(MemoryCrudRepository<Reminder>()));
    Get.put(AppointmentController(MemoryCrudRepository<Appointment>()));
    Get.put(RecordController(MemoryCrudRepository<HealthRecord>()));
    home = HomeController();
  });

  tearDown(Get.reset);

  Future<int> addMedicine(String name, {DateTime? start, DateTime? end}) async {
    final saved = await medicines.saveItem(Medicine(
      name: name,
      dosage: '500 mg',
      form: 'Tablet',
      startDate: start ?? now,
      endDate: end,
      createdAt: now,
      updatedAt: now,
    ));
    return saved!.id!;
  }

  Future<void> addReminder(int medicineId, String time, List<int> days,
      {bool enabled = true}) async {
    await reminders.save(Reminder(
      medicineId: medicineId,
      time: time,
      days: days,
      enabled: enabled,
    ));
  }

  test('one entry per reminder time, sorted by time', () async {
    final id = await addMedicine('Panadol');
    await addReminder(id, '21:00', [today]);
    await addReminder(id, '08:00', [today]);
    expect(home.todaysDoses.map((d) => d.time), ['08:00', '21:00']);
  });

  test('medicine without reminders is listed once, without a time, last', () async {
    final timed = await addMedicine('Aspirin');
    await addReminder(timed, '09:00', [today]);
    await addMedicine('Vitamin C');
    final doses = home.todaysDoses;
    expect(doses.map((d) => d.medicine.name), ['Aspirin', 'Vitamin C']);
    expect(doses.last.time, isNull);
  });

  test('reminders for other days, disabled ones and ended courses are excluded', () async {
    final onlyOtherDay = await addMedicine('Other day');
    await addReminder(onlyOtherDay, '10:00', [otherDay]);
    final disabled = await addMedicine('Disabled');
    await addReminder(disabled, '11:00', [today], enabled: false);
    final ended = await addMedicine(
      'Ended',
      start: now.subtract(const Duration(days: 10)),
      end: now.subtract(const Duration(days: 2)),
    );
    await addReminder(ended, '12:00', [today]);
    final future = await addMedicine('Not started', start: now.add(const Duration(days: 3)));
    await addReminder(future, '13:00', [today]);
    expect(home.todaysDoses, isEmpty);
  });

  test('empty when the user has no medicines', () {
    expect(home.todaysDoses, isEmpty);
  });
}
