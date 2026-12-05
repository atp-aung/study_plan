import '../../domain/entities/subject.dart';
import '../../domain/repositories/subject_repository.dart';
import '../datasources/subject_local_data_source.dart';
import '../models/subject_model.dart';

class SubjectRepositoryImpl implements SubjectRepository {
  const SubjectRepositoryImpl(this._localDataSource);

  final SubjectLocalDataSource _localDataSource;

  @override
  Future<List<Subject>> getSubjectsBySemester(int semesterId) async {
    final subjects = await _localDataSource.getSubjectsBySemester(semesterId);
    return subjects.map((subject) => subject.toEntity()).toList();
  }

  @override
  Future<Subject?> getSubjectById(int id) async {
    final subject = await _localDataSource.getSubjectById(id);
    return subject?.toEntity();
  }

  @override
  Future<List<Subject>> getActiveSubjectsBySemester(int semesterId) async {
    final subjects = await _localDataSource.getActiveSubjectsBySemester(
      semesterId,
    );
    return subjects.map((subject) => subject.toEntity()).toList();
  }

  @override
  Future<int> insertSubject(Subject subject) {
    return _localDataSource.insertSubject(SubjectModel.fromEntity(subject));
  }

  @override
  Future<int> updateSubject(Subject subject) {
    return _localDataSource.updateSubject(SubjectModel.fromEntity(subject));
  }

  @override
  Future<int> softDeleteSubject(int id) {
    return _localDataSource.softDeleteSubject(id);
  }
}
