import '../../core/errors/app_exception.dart';
import '../../data/models/reminder.dart';
import '../../widgets/app_snack.dart';
import '../crud_controller.dart';

class ReminderController extends CrudController<Reminder> {
  ReminderController(super.repository);

  @override
  List<Reminder> sorted(List<Reminder> list) =>
      list..sort((a, b) => a.time.compareTo(b.time));

  List<Reminder> forMedicine(int medicineId) =>
      items.where((r) => r.medicineId == medicineId).toList();

  Future<void> toggle(Reminder reminder, bool enabled) =>
      save(reminder.copyWith(enabled: enabled));

  /// Removes leftovers after a medicine is deleted (the database cascades
  /// this itself once the API is connected; extra deletes then just 404).
  Future<void> deleteForMedicine(int medicineId) async {
    final ids = forMedicine(medicineId).map((r) => r.id!).toList();
    for (final id in ids) {
      try {
        await repository.delete(id);
      } on Object catch (_) {
        // Already gone - nothing to do.
      }
    }
    await load(silent: true);
  }

  /// Replaces all reminders of a medicine with one reminder per time (same
  /// days for each). Used by the medicine form. Returns true on success.
  Future<bool> replaceSchedule({
    required int medicineId,
    required List<String> times,
    required List<int> days,
  }) async {
    try {
      await load(silent: true); // make sure existing reminders are known
      for (final old in forMedicine(medicineId)) {
        await repository.delete(old.id!);
      }
      for (final time in times) {
        await repository.create(
          Reminder(medicineId: medicineId, time: time, days: days),
        );
      }
      return true;
    } on Object catch (error) {
      AppSnack.error(errorMessage(error));
      return false;
    } finally {
      await load(silent: true);
    }
  }
}
