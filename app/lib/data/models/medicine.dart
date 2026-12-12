import '../../core/utils/formatters.dart';
import 'entity.dart';

class Medicine implements Entity<Medicine> {
  const Medicine({
    this.id,
    required this.name,
    required this.dosage,
    required this.form,
    required this.startDate,
    required this.createdAt,
    required this.updatedAt,
    this.instructions,
    this.endDate,
    this.notes,
  });

  static const forms = ['Tablet', 'Capsule', 'Syrup', 'Injection', 'Drops', 'Other'];

  @override
  final int? id;
  final String name;
  final String dosage;
  final String form;
  final String? instructions;
  final DateTime startDate;
  final DateTime? endDate;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// True while today is within [startDate]..[endDate] (open-ended if no end).
  bool isActiveOn(DateTime day) {
    final d = DateTime(day.year, day.month, day.day);
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    if (d.isBefore(start)) return false;
    return endDate == null || !d.isAfter(endDate!);
  }

  @override
  Medicine withId(int id) => Medicine(
        id: id,
        name: name,
        dosage: dosage,
        form: form,
        instructions: instructions,
        startDate: startDate,
        endDate: endDate,
        notes: notes,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );

  factory Medicine.fromJson(Map<String, dynamic> json) => Medicine(
        id: json['id'] as int?,
        name: json['name'] as String,
        dosage: json['dosage'] as String,
        form: json['form'] as String,
        instructions: json['instructions'] as String?,
        startDate: DateTime.parse(json['start_date'] as String),
        endDate: json['end_date'] == null
            ? null
            : DateTime.parse(json['end_date'] as String),
        notes: json['notes'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String),
        updatedAt: DateTime.parse(json['updated_at'] as String),
      );

  /// Body for POST/PUT. Server-controlled fields (id, timestamps) are omitted.
  Map<String, dynamic> toJson() => {
        'name': name,
        'dosage': dosage,
        'form': form,
        'instructions': instructions,
        'start_date': Fmt.dateKey(startDate),
        'end_date': endDate == null ? null : Fmt.dateKey(endDate!),
        'notes': notes,
      };
}
