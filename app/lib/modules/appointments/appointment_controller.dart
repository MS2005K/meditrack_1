import '../../data/models/appointment.dart';
import '../crud_controller.dart';

class AppointmentController extends CrudController<Appointment> {
  AppointmentController(super.repository);

  @override
  List<Appointment> sorted(List<Appointment> list) =>
      list..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

  List<Appointment> get upcoming {
    final now = DateTime.now();
    return items.where((a) => a.isUpcoming(now)).toList();
  }

  /// Newest first.
  List<Appointment> get past {
    final now = DateTime.now();
    return items.where((a) => !a.isUpcoming(now)).toList().reversed.toList();
  }

  Appointment? get next => upcoming.isEmpty ? null : upcoming.first;
}
