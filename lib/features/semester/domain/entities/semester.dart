final class Semester {
  const Semester({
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
  final DateTime? startDate;
  final DateTime? endDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is Semester &&
            id == other.id &&
            name == other.name &&
            status == other.status &&
            academicYear == other.academicYear &&
            startDate == other.startDate &&
            endDate == other.endDate &&
            createdAt == other.createdAt &&
            updatedAt == other.updatedAt;
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    status,
    academicYear,
    startDate,
    endDate,
    createdAt,
    updatedAt,
  );
}
