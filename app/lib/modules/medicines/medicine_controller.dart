import 'package:get/get.dart';

import '../../data/models/medicine.dart';
import '../crud_controller.dart';
import '../reminders/reminder_controller.dart';

class MedicineController extends CrudController<Medicine> {
  MedicineController(super.repository);

  @override
  List<Medicine> sorted(List<Medicine> list) =>
      list..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  int get activeCount {
    final today = DateTime.now();
    return items.where((m) => m.isActiveOn(today)).length;
  }

  /// Deleting a medicine also removes its reminders.
  @override
  Future<bool> remove(int id) async {
    final ok = await super.remove(id);
    if (ok) await Get.find<ReminderController>().deleteForMedicine(id);
    return ok;
  }
}
