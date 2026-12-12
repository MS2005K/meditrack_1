import 'entity.dart';

/// A daily/weekly medication reminder for one medicine.
class Reminder implements Entity<Reminder> {
  const Reminder({
    this.id,
    required this.medicineId,
    required this.time,
    required this.days,
    this.enabled = true,
  });

  @override
  final int? id;
  final int medicineId;

  /// "HH:mm" (24h), matches the MySQL TIME column.
  final String time;

  /// ISO weekdays: 1 = Monday ... 7 = Sunday.
  final List<int> days;
  final bool enabled;

  static const dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  bool get isEveryDay => days.length == 7;

  Reminder copyWith({bool? enabled}) => Reminder(
        id: id,
        medicineId: medicineId,
        time: time,
        days: days,
        enabled: enabled ?? this.enabled,
      );

  @override
  Reminder withId(int id) => Reminder(
        id: id,
        medicineId: medicineId,
        time: time,
        days: days,
        enabled: enabled,
      );

  factory Reminder.fromJson(Map<String, dynamic> json) => Reminder(
        id: json['id'] as int?,
        medicineId: json['medicine_id'] as int,
        time: json['time'] as String,
        days: List<int>.from(json['days'] as List),
        enabled: json['enabled'] as bool? ?? true,
      );

  Map<String, dynamic> toJson() => {
        'medicine_id': medicineId,
        'time': time,
        'days': days,
        'enabled': enabled,
      };
}
