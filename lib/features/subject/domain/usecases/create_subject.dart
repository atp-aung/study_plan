import '../entities/subject.dart';
import '../repositories/subject_repository.dart';

class CreateSubject {
  const CreateSubject(this._repository);

  final SubjectRepository _repository;

  Future<int> call(Subject subject) => _repository.insertSubject(subject);
}
