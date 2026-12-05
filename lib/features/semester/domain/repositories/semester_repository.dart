import '../entities/semester.dart';

abstract interface class SemesterRepository {
  Future<List<Semester>> getAllSemesters();

  Future<Semester?> getSemesterById(int id);

  Future<Semester?> getActiveSemester();

  Future<int> insertSemester(Semester semester);

  Future<int> updateSemester(Semester semester);

  Future<int> deleteSemester(int id);
}
