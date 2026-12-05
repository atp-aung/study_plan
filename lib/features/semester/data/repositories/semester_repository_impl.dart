import '../../domain/entities/semester.dart';
import '../../domain/repositories/semester_repository.dart';
import '../datasources/semester_local_data_source.dart';
import '../models/semester_model.dart';

class SemesterRepositoryImpl implements SemesterRepository {
  const SemesterRepositoryImpl(this._localDataSource);

  final SemesterLocalDataSource _localDataSource;

  @override
  Future<List<Semester>> getAllSemesters() async {
    final semesters = await _localDataSource.getAllSemesters();
    return semesters.map((semester) => semester.toEntity()).toList();
  }

  @override
  Future<Semester?> getSemesterById(int id) async {
    final semester = await _localDataSource.getSemesterById(id);
    return semester?.toEntity();
  }

  @override
  Future<Semester?> getActiveSemester() async {
    final semester = await _localDataSource.getActiveSemester();
    return semester?.toEntity();
  }

  @override
  Future<int> insertSemester(Semester semester) {
    return _localDataSource.insertSemester(SemesterModel.fromEntity(semester));
  }

  @override
  Future<int> updateSemester(Semester semester) {
    return _localDataSource.updateSemester(SemesterModel.fromEntity(semester));
  }

  @override
  Future<int> deleteSemester(int id) {
    return _localDataSource.deleteSemester(id);
  }
}
