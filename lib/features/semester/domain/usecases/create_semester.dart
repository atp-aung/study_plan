import '../entities/semester.dart';
import '../repositories/semester_repository.dart';

class CreateSemester {
  const CreateSemester(this._repository);

  final SemesterRepository _repository;

  Future<int> call(Semester semester) => _repository.insertSemester(semester);
}
