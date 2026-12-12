import '../../data/models/appointment.dart';
import '../../data/models/medicine.dart';
import 'dose_payload.dart';
import '../../data/models/reminder.dart';

/// One local alarm to schedule.
class PlannedAlarm {
  const PlannedAlarm({
    required this.id,
    required this.title,
    required this.body,
    required this.at,
    required this.weekly,
    this.payload,
    this.doseActions = false,
  });

  final int id;
  final String title;
  final String body;

  /// First fire time (device local time).
  final DateTime at;

  /// True = repeats every week at this weekday/time (ongoing medicines).
  final bool weekly;

  /// Opaque text handed back when the notification or one of its buttons is
  /// pressed (see DosePayload).
  final String? payload;

  /// Show Taken / Skip buttons on this notification.
  final bool doseActions;
}

/// Pure planner (no plugins) that turns medicines + reminders into alarms.
/// - Ongoing medicine (no end date): one weekly repeating alarm per weekday.
/// - Medicine with an end date: one-off alarms until that date, so nothing
///   rings after the course is finished. Capped by [maxAlarms].
abstract final class ReminderPlan {
  static const maxAlarms = 400;

  /// Minutes after a dose time when "did you take it?" follow-ups ring.
  static const followUpMinutes = [15, 45];

  static String dateKeyOf(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Key of one dose slot, shared with the dose log ("medicineId|yyyy-MM-dd|HH:mm").
  static String slotKey(int medicineId, DateTime date, String time) =>
      '$medicineId|${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}|$time';

  /// Main alarms plus follow-ups for [doneSlots] that are not yet marked.
  static List<PlannedAlarm> build({
    required List<Medicine> medicines,
    required List<Reminder> reminders,
    required DateTime now,
    Set<String> doneSlots = const {},
    List<Appointment> appointments = const [],
  }) =>
      [
        ..._mainAlarms(medicines, reminders, now),
        ..._followUps(medicines, reminders, now, doneSlots),
        ...appointmentAlarms(appointments, now),
      ];

  /// Hours before an appointment when a reminder rings (a day ahead, then 1 h).
  static const appointmentLeadHours = [24, 1];

  /// One-off reminders for upcoming appointments that are still in the future.
  static List<PlannedAlarm> appointmentAlarms(List<Appointment> list, DateTime now) {
    final alarms = <PlannedAlarm>[];
    for (final a in list) {
      if (a.id == null || a.status != Appointment.upcoming) continue;
      for (var n = 0; n < appointmentLeadHours.length; n++) {
        final lead = appointmentLeadHours[n];
        final at = a.scheduledAt.subtract(Duration(hours: lead));
        if (!at.isAfter(now)) continue;
        final where = a.location == null ? '' : ' at ${a.location}';
        alarms.add(PlannedAlarm(
          id: 800000000 + a.id! * 2 + n,
          title: lead >= 24 ? 'Appointment tomorrow' : 'Appointment in 1 hour',
          body: 'Visit with ${a.doctorName}$where.',
          at: at,
          weekly: false,
        ));
      }
    }
    return alarms;
  }

  /// For today and tomorrow only: if a dose is still unmarked after its time,
  /// ring again at +15 and +45 minutes. They are one-off alarms that are
  /// rebuilt (and dropped for marked doses) whenever the app updates the plan.
  static List<PlannedAlarm> _followUps(
    List<Medicine> medicines,
    List<Reminder> reminders,
    DateTime now,
    Set<String> doneSlots,
  ) {
    final byId = {for (final m in medicines) if (m.id != null) m.id!: m};
    final alarms = <PlannedAlarm>[];
    for (final r in reminders) {
      final medicine = byId[r.medicineId];
      if (!r.enabled || r.id == null || medicine == null) continue;
      final parts = r.time.split(':');
      for (var dayOffset = 0; dayOffset < 2; dayOffset++) {
        final day = DateTime(now.year, now.month, now.day + dayOffset);
        if (!r.days.contains(day.weekday) || !medicine.isActiveOn(day)) continue;
        if (doneSlots.contains(slotKey(medicine.id!, day, r.time))) continue;
        for (var n = 0; n < followUpMinutes.length; n++) {
          final at = DateTime(day.year, day.month, day.day, int.parse(parts[0]),
              int.parse(parts[1]) + followUpMinutes[n]);
          if (!at.isAfter(now)) continue;
          alarms.add(PlannedAlarm(
            id: 900000000 + r.id! * 10 + dayOffset * 2 + n,
            title: 'Did you take ${medicine.name}?',
            body: 'Your ${r.time} dose is not marked yet. Tap Taken below.',
            at: at,
            weekly: false,
            doseActions: true,
            payload: DosePayload(
                    kind: 'f',
                    medicineId: medicine.id!,
                    time: r.time,
                    date: dateKeyOf(day))
                .encode(),
          ));
        }
      }
    }
    return alarms;
  }

  static List<PlannedAlarm> _mainAlarms(
    List<Medicine> medicines,
    List<Reminder> reminders,
    DateTime now,
  ) {
    final byId = {for (final m in medicines) if (m.id != null) m.id!: m};
    final alarms = <PlannedAlarm>[];
    for (final r in reminders) {
      final medicine = byId[r.medicineId];
      if (!r.enabled || r.id == null || medicine == null) continue;
      final parts = r.time.split(':');
      final hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);
      final title = 'Time for ${medicine.name}';
      final body = 'Dosage: ${medicine.dosage}';
      final end = medicine.endDate;

      for (final weekday in r.days) {
        final id = r.id! * 10 + (weekday - 1);
        final first = _nextOccurrence(now, weekday, hour, minute);
        if (end == null) {
          alarms.add(PlannedAlarm(
              id: id,
              title: title,
              body: body,
              at: first,
              weekly: true,
              doseActions: true,
              payload: DosePayload(kind: 'm', medicineId: medicine.id!, time: r.time)
                  .encode()));
        } else {
          final last = DateTime(end.year, end.month, end.day, 23, 59, 59);
          var at = first;
          var n = 0;
          while (!at.isAfter(last) && alarms.length < maxAlarms) {
            alarms.add(PlannedAlarm(
                id: 100000 + id * 1000 + n,
                title: title,
                body: body,
                at: at,
                weekly: false,
                doseActions: true,
                payload: DosePayload(
                        kind: 'm',
                        medicineId: medicine.id!,
                        time: r.time,
                        date: dateKeyOf(at))
                    .encode()));
            at = DateTime(at.year, at.month, at.day + 7, hour, minute);
            n++;
          }
        }
      }
    }
    return alarms.take(maxAlarms).toList();
  }

  static DateTime _nextOccurrence(DateTime now, int isoWeekday, int hour, int minute) {
    var day = DateTime(now.year, now.month, now.day, hour, minute);
    while (day.weekday != isoWeekday || !day.isAfter(now)) {
      day = DateTime(day.year, day.month, day.day + 1, hour, minute);
    }
    return day;
  }
}
