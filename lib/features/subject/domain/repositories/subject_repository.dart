import '../entities/subject.dart';

abstract interface class SubjectRepository {
  Future<List<Subject>> getSubjectsBySemester(int semesterId);

  Future<Subject?> getSubjectById(int id);

  Future<List<Subject>> getActiveSubjectsBySemester(int semesterId);

  Future<int> insertSubject(Subject subject);

  Future<int> updateSubject(Subject subject);

  Future<int> softDeleteSubject(int id);
}
