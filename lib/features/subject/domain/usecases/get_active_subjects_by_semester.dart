import '../entities/subject.dart';
import '../repositories/subject_repository.dart';

class GetActiveSubjectsBySemester {
  const GetActiveSubjectsBySemester(this._repository);

  final SubjectRepository _repository;

  Future<List<Subject>> call(int semesterId) {
    return _repository.getActiveSubjectsBySemester(semesterId);
  }
}
