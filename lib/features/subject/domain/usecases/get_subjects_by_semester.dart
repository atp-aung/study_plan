import '../entities/subject.dart';
import '../repositories/subject_repository.dart';

class GetSubjectsBySemester {
  const GetSubjectsBySemester(this._repository);

  final SubjectRepository _repository;

  Future<List<Subject>> call(int semesterId) {
    return _repository.getSubjectsBySemester(semesterId);
  }
}
