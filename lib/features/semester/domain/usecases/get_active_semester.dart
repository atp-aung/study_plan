import '../entities/semester.dart';
import '../repositories/semester_repository.dart';

class GetActiveSemester {
  const GetActiveSemester(this._repository);

  final SemesterRepository _repository;

  Future<Semester?> call() => _repository.getActiveSemester();
}
