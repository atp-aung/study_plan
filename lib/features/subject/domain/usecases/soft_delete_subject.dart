import '../repositories/subject_repository.dart';

class SoftDeleteSubject {
  const SoftDeleteSubject(this._repository);

  final SubjectRepository _repository;

  Future<int> call(int id) => _repository.softDeleteSubject(id);
}
