import '../entities/semester.dart';
import '../repositories/semester_repository.dart';

class UpdateSemester {
  const UpdateSemester(this._repository);

  final SemesterRepository _repository;

  Future<int> call(Semester semester) => _repository.updateSemester(semester);
}
