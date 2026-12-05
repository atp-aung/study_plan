import '../repositories/semester_repository.dart';

class DeleteSemester {
  const DeleteSemester(this._repository);

  final SemesterRepository _repository;

  Future<int> call(int id) => _repository.deleteSemester(id);
}
