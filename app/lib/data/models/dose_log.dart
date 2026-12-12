/// What the user did with one scheduled dose. A past dose with NO log is
/// shown as "missed" by the app, so only these two states are stored.
enum DoseStatus { taken, skipped }

class DoseLog {
  const DoseLog({
    required this.id,
    required this.medicineId,
    required this.date,
    required this.time,
    required this.status,
  });

  final int id;
  final int medicineId;

  /// The user's local day, "yyyy-MM-dd".
  final String date;

  /// "HH:mm" of the scheduled dose ("00:00" for a medicine without reminder times).
  final String time;
  final DoseStatus status;

  factory DoseLog.fromJson(Map<String, dynamic> json) => DoseLog(
        id: json['id'] as int,
        medicineId: json['medicine_id'] as int,
        date: json['date'] as String,
        time: json['time'] as String,
        status: DoseStatus.values.byName(json['status'] as String),
      );
}
