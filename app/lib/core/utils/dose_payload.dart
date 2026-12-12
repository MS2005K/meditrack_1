import 'dart:convert';

import 'formatters.dart';

/// What a medicine notification carries, so its Taken / Skip buttons can mark
/// the right dose without opening the app.
/// - [kind] 'm' = main alarm, 'f' = "did you take it?" follow-up.
/// - [date] is known for one-off alarms and follow-ups; weekly repeating
///   alarms leave it null and the handler uses the latest occurrence of [time].
/// - [logId] is only set on the short-lived "marked" confirmation (for Undo).
class DosePayload {
  const DosePayload({
    required this.kind,
    required this.medicineId,
    required this.time,
    this.date,
    this.logId,
  });

  final String kind;
  final int medicineId;
  final String time;
  final String? date;
  final int? logId;

  bool get isFollowUp => kind == 'f';

  String encode() => jsonEncode({
        't': 'dose',
        'k': kind,
        'm': medicineId,
        's': time,
        if (date != null) 'd': date,
        if (logId != null) 'l': logId,
      });

  DosePayload withLog(int id) => DosePayload(
      kind: kind, medicineId: medicineId, time: time, date: date, logId: id);

  /// Null when [raw] is empty or not a dose payload (e.g. an appointment).
  static DosePayload? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final j = jsonDecode(raw);
      if (j is! Map<String, dynamic> || j['t'] != 'dose') return null;
      return DosePayload(
        kind: j['k'] as String,
        medicineId: j['m'] as int,
        time: j['s'] as String,
        date: j['d'] as String?,
        logId: j['l'] as int?,
      );
    } on Object {
      return null;
    }
  }

  /// The date this dose belongs to: the stored date, or the most recent
  /// occurrence of [time] (today if it has passed, otherwise yesterday).
  String dateKey(DateTime now) {
    if (date != null) return date!;
    final parts = time.split(':');
    final at = DateTime(
        now.year, now.month, now.day, int.parse(parts[0]), int.parse(parts[1]));
    final day = at.isAfter(now) ? DateTime(now.year, now.month, now.day - 1) : now;
    return Fmt.dateKey(day);
  }
}
