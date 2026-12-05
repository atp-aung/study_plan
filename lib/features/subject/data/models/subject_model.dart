import '../../domain/entities/subject.dart';

class SubjectModel {
  const SubjectModel({
    this.id,
    required this.semesterId,
    required this.name,
    this.code,
    required this.color,
    required this.priority,
    this.description,
    this.teacher,
    this.deletedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final int semesterId;
  final String name;
  final String? code;
  final String color;
  final String priority;
  final String? description;
  final String? teacher;
  final String? deletedAt;
  final String createdAt;
  final String updatedAt;

  factory SubjectModel.fromMap(Map<String, Object?> map) {
    return SubjectModel(
      id: map['id'] as int?,
      semesterId: map['semester_id'] as int,
      name: map['name'] as String,
      code: map['code'] as String?,
      color: map['color'] as String,
      priority: map['priority'] as String,
      description: map['description'] as String?,
      teacher: map['teacher'] as String?,
      deletedAt: map['deleted_at'] as String?,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
    );
  }

  factory SubjectModel.fromEntity(Subject subject) {
    return SubjectModel(
      id: subject.id,
      semesterId: subject.semesterId,
      name: subject.name,
      code: subject.code,
      color: subject.color,
      priority: subject.priority,
      description: subject.description,
      teacher: subject.teacher,
      deletedAt: subject.deletedAt?.toIso8601String(),
      createdAt: subject.createdAt.toIso8601String(),
      updatedAt: subject.updatedAt.toIso8601String(),
    );
  }

  Subject toEntity() {
    return Subject(
      id: id,
      semesterId: semesterId,
      name: name,
      code: code,
      color: color,
      priority: priority,
      description: description,
      teacher: teacher,
      deletedAt: deletedAt == null ? null : DateTime.parse(deletedAt!),
      createdAt: DateTime.parse(createdAt),
      updatedAt: DateTime.parse(updatedAt),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'semester_id': semesterId,
      'name': name,
      'code': code,
      'color': color,
      'priority': priority,
      'description': description,
      'teacher': teacher,
      'deleted_at': deletedAt,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}
