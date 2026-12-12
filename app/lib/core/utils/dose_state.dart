import '../../data/models/dose_log.dart';

/// Where one scheduled dose stands right now.
enum DoseState { taken, skipped, upcoming, due, missed, anytime }

/// A dose still unmarked this long after its time counts as missed.
const doseGrace = Duration(minutes: 30);

/// Pure rule used by the Today list (and unit-tested).
/// [time] is "HH:mm" or null when the medicine has no reminder times.
DoseState doseState({
  required String? time,
  required DoseStatus? logged,
  required DateTime now,
}) {
  if (logged == DoseStatus.taken) return DoseState.taken;
  if (logged == DoseStatus.skipped) return DoseState.skipped;
  if (time == null) return DoseState.anytime;
  final parts = time.split(':');
  final at = DateTime(now.year, now.month, now.day, int.parse(parts[0]), int.parse(parts[1]));
  if (now.isBefore(at)) return DoseState.upcoming;
  return now.isBefore(at.add(doseGrace)) ? DoseState.due : DoseState.missed;
}
