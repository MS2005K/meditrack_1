import 'entity.dart';

class Appointment implements Entity<Appointment> {
  const Appointment({
    this.id,
    required this.doctorName,
    required this.scheduledAt,
    required this.createdAt,
    required this.updatedAt,
    this.specialty,
    this.location,
    this.notes,
    this.status = upcoming,
  });

  static const upcoming = 'upcoming';
  static const completed = 'completed';
  static const cancelled = 'cancelled';
  static const statuses = [upcoming, completed, cancelled];

  @override
  final int? id;
  final String doctorName;
  final String? specialty;
  final String? location;
  final DateTime scheduledAt;
  final String? notes;
  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Shown in the "Upcoming" list: still planned and not in the past.
  bool isUpcoming(DateTime now) => status == upcoming && !scheduledAt.isBefore(now);

  @override
  Appointment withId(int id) => Appointment(
        id: id,
        doctorName: doctorName,
        specialty: specialty,
        location: location,
        scheduledAt: scheduledAt,
        notes: notes,
        status: status,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );

  factory Appointment.fromJson(Map<String, dynamic> json) => Appointment(
        id: json['id'] as int?,
        doctorName: json['doctor_name'] as String,
        specialty: json['specialty'] as String?,
        location: json['location'] as String?,
        scheduledAt: DateTime.parse(json['scheduled_at'] as String).toLocal(),
        notes: json['notes'] as String?,
        status: json['status'] as String? ?? upcoming,
        createdAt: DateTime.parse(json['created_at'] as String),
        updatedAt: DateTime.parse(json['updated_at'] as String),
      );

  Map<String, dynamic> toJson() => {
        'doctor_name': doctorName,
        'specialty': specialty,
        'location': location,
        'scheduled_at': scheduledAt.toUtc().toIso8601String(),
        'notes': notes,
        'status': status,
      };
}
