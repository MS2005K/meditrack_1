import '../../core/utils/formatters.dart';
import 'entity.dart';

class HealthRecord implements Entity<HealthRecord> {
  const HealthRecord({
    this.id,
    required this.title,
    required this.type,
    required this.recordDate,
    required this.createdAt,
    required this.updatedAt,
    this.provider,
    this.notes,
    this.hasImage = false,
  });

  static const types = [
    'Lab report',
    'Prescription',
    'Vaccination',
    'Doctor note',
    'Other',
  ];

  @override
  final int? id;
  final String title;
  final String type;
  final DateTime recordDate;
  final String? provider;
  final String? notes;
  final bool hasImage;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  HealthRecord withId(int id) => HealthRecord(
        id: id,
        title: title,
        type: type,
        recordDate: recordDate,
        provider: provider,
        notes: notes,
        hasImage: hasImage,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );

  factory HealthRecord.fromJson(Map<String, dynamic> json) => HealthRecord(
        id: json['id'] as int?,
        title: json['title'] as String,
        type: json['record_type'] as String,
        recordDate: DateTime.parse(json['record_date'] as String),
        provider: json['provider'] as String?,
        notes: json['notes'] as String?,
        hasImage: json['has_image'] == true,
        createdAt: DateTime.parse(json['created_at'] as String),
        updatedAt: DateTime.parse(json['updated_at'] as String),
      );

  Map<String, dynamic> toJson() => {
        'title': title,
        'record_type': type,
        'record_date': Fmt.dateKey(recordDate),
        'provider': provider,
        'notes': notes,
      };
}
