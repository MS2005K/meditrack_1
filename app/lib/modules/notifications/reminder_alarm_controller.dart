import 'package:get/get.dart';

import '../../core/services/local_notifier.dart';
import '../../core/utils/reminder_plan.dart';
import '../authentication/session_aware.dart';
import '../appointments/appointment_controller.dart';
import '../dashboard/dose_controller.dart';
import '../medicines/medicine_controller.dart';
import '../reminders/reminder_controller.dart';
import '../settings/notification_prefs_controller.dart';

/// Keeps the phone's local alarms (and missed-dose follow-ups) in sync with the
/// user's medicines, reminders and dose marks. Cancels everything on sign-out so alarms never leak to the next user.
class ReminderAlarmController extends GetxController with SessionAware {
  ReminderAlarmController(this._notifier);

  final LocalNotifier _notifier;
  final _workers = <Worker>[];

  @override
  void onSignedIn() {
    _notifier.requestPermission();
    final medicines = Get.find<MedicineController>();
    final reminders = Get.find<ReminderController>();
    final prefs = Get.find<NotificationPrefsController>();
    final appointments = Get.find<AppointmentController>();
    for (final w in _workers) {
      w.dispose();
    }
    _workers
      ..clear()
      ..add(debounce(medicines.items, (_) => _sync(), time: const Duration(milliseconds: 500)))
      ..add(debounce(reminders.items, (_) => _sync(), time: const Duration(milliseconds: 500)))
      ..add(debounce(appointments.items, (_) => _sync(), time: const Duration(milliseconds: 500)))
      ..add(ever(prefs.values, (_) => _sync()))
      // Marking a dose as taken/skipped drops its follow-up reminders.
      ..add(ever(Get.find<DoseController>().logs, (_) => _sync()));
    medicines.load(silent: true);
    reminders.load(silent: true);
    appointments.load(silent: true);
  }

  @override
  void onSignedOut() {
    for (final w in _workers) {
      w.dispose();
    }
    _workers.clear();
    _notifier.cancelAll();
  }

  Future<void> _sync() async {
    final values = Get.find<NotificationPrefsController>().values;
    final medicinesOn = values[NotificationPrefsController.medicineReminders] ?? true;
    final appointmentsOn = values[NotificationPrefsController.appointmentReminders] ?? true;
    final now = DateTime.now();
    final alarms = ReminderPlan.build(
      medicines: medicinesOn ? Get.find<MedicineController>().items.toList() : const [],
      reminders: medicinesOn ? Get.find<ReminderController>().items.toList() : const [],
      now: now,
      doneSlots: Get.find<DoseController>().markedSlots,
      appointments: appointmentsOn ? Get.find<AppointmentController>().items.toList() : const [],
    );
    if (alarms.isEmpty) return _notifier.cancelAll();
    await _notifier.scheduleAll(alarms);
  }
}
