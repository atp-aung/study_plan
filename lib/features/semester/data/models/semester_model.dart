import '../../domain/entities/semester.dart';

class SemesterModel {
  const SemesterModel({
    this.id,
    required this.name,
    required this.status,
    this.academicYear,
    this.startDate,
    this.endDate,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final String name;
  final String status;
  final String? academicYear;
  final String? startDate;
  final String? endDate;
  final String createdAt;
  final String updatedAt;

  factory SemesterModel.fromMap(Map<String, Object?> map) {
    return SemesterModel(
      id: map['id'] as int?,
      name: map['name'] as String,
      status: map['status'] as String,
      academicYear: map['academic_year'] as String?,
      startDate: map['start_date'] as String?,
      endDate: map['end_date'] as String?,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
    );
  }

  factory SemesterModel.fromEntity(Semester semester) {
    return SemesterModel(
      id: semester.id,
      name: semester.name,
      status: semester.status,
      academicYear: semester.academicYear,
      startDate: _formatDateOnly(semester.startDate),
      endDate: _formatDateOnly(semester.endDate),
      createdAt: semester.createdAt.toIso8601String(),
      updatedAt: semester.updatedAt.toIso8601String(),
    );
  }

  Semester toEntity() {
    return Semester(
      id: id,
      name: name,
      status: status,
      academicYear: academicYear,
      startDate: _parseDateOnly(startDate),
      endDate: _parseDateOnly(endDate),
      createdAt: DateTime.parse(createdAt),
      updatedAt: DateTime.parse(updatedAt),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'name': name,
      'status': status,
      'academic_year': academicYear,
      'start_date': startDate,
      'end_date': endDate,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}

DateTime? _parseDateOnly(String? value) {
  if (value == null) {
    return null;
  }

  final date = DateTime.parse(value);
  return DateTime.utc(date.year, date.month, date.day);
}

String? _formatDateOnly(DateTime? value) {
  if (value == null) {
    return null;
  }

  final year = value.year.toString().padLeft(4, '0');
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}
