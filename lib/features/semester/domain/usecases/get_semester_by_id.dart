import '../entities/semester.dart';
import '../repositories/semester_repository.dart';

class GetSemesterById {
  const GetSemesterById(this._repository);

  final SemesterRepository _repository;

  Future<Semester?> call(int id) => _repository.getSemesterById(id);
}
