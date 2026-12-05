import '../entities/subject.dart';
import '../repositories/subject_repository.dart';

class UpdateSubject {
  const UpdateSubject(this._repository);

  final SubjectRepository _repository;

  Future<int> call(Subject subject) => _repository.updateSubject(subject);
}
