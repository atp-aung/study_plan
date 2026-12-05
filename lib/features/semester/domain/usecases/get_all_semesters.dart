import '../entities/semester.dart';
import '../repositories/semester_repository.dart';

class GetAllSemesters {
  const GetAllSemesters(this._repository);

  final SemesterRepository _repository;

  Future<List<Semester>> call() => _repository.getAllSemesters();
}
