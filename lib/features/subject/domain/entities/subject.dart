final class Subject {
  const Subject({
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
  final DateTime? deletedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is Subject &&
            id == other.id &&
            semesterId == other.semesterId &&
            name == other.name &&
            code == other.code &&
            color == other.color &&
            priority == other.priority &&
            description == other.description &&
            teacher == other.teacher &&
            deletedAt == other.deletedAt &&
            createdAt == other.createdAt &&
            updatedAt == other.updatedAt;
  }

  @override
  int get hashCode => Object.hash(
    id,
    semesterId,
    name,
    code,
    color,
    priority,
    description,
    teacher,
    deletedAt,
    createdAt,
    updatedAt,
  );
}
