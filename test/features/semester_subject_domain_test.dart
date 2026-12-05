import 'package:flutter_test/flutter_test.dart';
import 'package:study_plan/features/semester/domain/entities/semester.dart';
import 'package:study_plan/features/semester/domain/repositories/semester_repository.dart';
import 'package:study_plan/features/semester/domain/usecases/create_semester.dart';
import 'package:study_plan/features/semester/domain/usecases/delete_semester.dart';
import 'package:study_plan/features/semester/domain/usecases/get_active_semester.dart';
import 'package:study_plan/features/semester/domain/usecases/get_all_semesters.dart';
import 'package:study_plan/features/semester/domain/usecases/get_semester_by_id.dart';
import 'package:study_plan/features/semester/domain/usecases/update_semester.dart';
import 'package:study_plan/features/subject/domain/entities/subject.dart';
import 'package:study_plan/features/subject/domain/repositories/subject_repository.dart';
import 'package:study_plan/features/subject/domain/usecases/create_subject.dart';
import 'package:study_plan/features/subject/domain/usecases/get_active_subjects_by_semester.dart';
import 'package:study_plan/features/subject/domain/usecases/get_subject_by_id.dart';
import 'package:study_plan/features/subject/domain/usecases/get_subjects_by_semester.dart';
import 'package:study_plan/features/subject/domain/usecases/soft_delete_subject.dart';
import 'package:study_plan/features/subject/domain/usecases/update_subject.dart';

void main() {
  group('Domain entities', () {
    test('Semester supports value equality and nullable academic dates', () {
      final first = _semester();
      final second = _semester();

      expect(first, second);
      expect(first.hashCode, second.hashCode);
      expect(first.academicYear, isNull);
      expect(first.startDate, isNull);
      expect(first.endDate, isNull);
    });

    test('Subject supports value equality and nullable metadata', () {
      final first = _subject();
      final second = _subject();

      expect(first, second);
      expect(first.hashCode, second.hashCode);
      expect(first.code, isNull);
      expect(first.description, isNull);
      expect(first.teacher, isNull);
      expect(first.deletedAt, isNull);
    });
  });

  group('Semester use cases', () {
    test('GetAllSemesters returns repository results', () async {
      final repository = _FakeSemesterRepository()..allResult = [_semester()];

      expect(await GetAllSemesters(repository).call(), repository.allResult);
    });

    test('GetSemesterById forwards the requested ID', () async {
      final repository = _FakeSemesterRepository()..byIdResult = _semester();

      final result = await GetSemesterById(repository).call(42);

      expect(result, _semester());
      expect(repository.requestedId, 42);
    });

    test('GetActiveSemester returns the active repository result', () async {
      final repository = _FakeSemesterRepository()
        ..activeResult = _semester(status: 'active');

      expect(
        await GetActiveSemester(repository).call(),
        repository.activeResult,
      );
    });

    test('CreateSemester forwards the entity and returns its ID', () async {
      final repository = _FakeSemesterRepository()..insertResult = 17;
      final semester = _semester();

      expect(await CreateSemester(repository).call(semester), 17);
      expect(repository.insertedSemester, semester);
    });

    test(
      'UpdateSemester forwards the entity and returns affected rows',
      () async {
        final repository = _FakeSemesterRepository()..updateResult = 1;
        final semester = _semester();

        expect(await UpdateSemester(repository).call(semester), 1);
        expect(repository.updatedSemester, semester);
      },
    );

    test('DeleteSemester forwards the ID and returns affected rows', () async {
      final repository = _FakeSemesterRepository()..deleteResult = 1;

      expect(await DeleteSemester(repository).call(42), 1);
      expect(repository.requestedId, 42);
    });
  });

  group('Subject use cases', () {
    test('GetSubjectsBySemester forwards the semester ID', () async {
      final repository = _FakeSubjectRepository()
        ..subjectsResult = [_subject()];

      final result = await GetSubjectsBySemester(repository).call(5);

      expect(result, repository.subjectsResult);
      expect(repository.requestedSemesterId, 5);
    });

    test('GetSubjectById forwards the requested ID', () async {
      final repository = _FakeSubjectRepository()..byIdResult = _subject();

      final result = await GetSubjectById(repository).call(11);

      expect(result, _subject());
      expect(repository.requestedId, 11);
    });

    test(
      'GetActiveSubjectsBySemester returns active repository results',
      () async {
        final repository = _FakeSubjectRepository()
          ..activeSubjectsResult = [_subject()];

        final result = await GetActiveSubjectsBySemester(repository).call(5);

        expect(result, repository.activeSubjectsResult);
        expect(repository.requestedSemesterId, 5);
      },
    );

    test('CreateSubject forwards the entity and returns its ID', () async {
      final repository = _FakeSubjectRepository()..insertResult = 19;
      final subject = _subject();

      expect(await CreateSubject(repository).call(subject), 19);
      expect(repository.insertedSubject, subject);
    });

    test(
      'UpdateSubject forwards the entity and returns affected rows',
      () async {
        final repository = _FakeSubjectRepository()..updateResult = 1;
        final subject = _subject();

        expect(await UpdateSubject(repository).call(subject), 1);
        expect(repository.updatedSubject, subject);
      },
    );

    test('SoftDeleteSubject delegates a soft-delete request', () async {
      final repository = _FakeSubjectRepository()..softDeleteResult = 1;

      expect(await SoftDeleteSubject(repository).call(11), 1);
      expect(repository.softDeletedId, 11);
    });
  });
}

class _FakeSemesterRepository implements SemesterRepository {
  List<Semester> allResult = [];
  Semester? byIdResult;
  Semester? activeResult;
  Semester? insertedSemester;
  Semester? updatedSemester;
  int? requestedId;
  int insertResult = 1;
  int updateResult = 1;
  int deleteResult = 1;

  @override
  Future<List<Semester>> getAllSemesters() async => allResult;

  @override
  Future<Semester?> getSemesterById(int id) async {
    requestedId = id;
    return byIdResult;
  }

  @override
  Future<Semester?> getActiveSemester() async => activeResult;

  @override
  Future<int> insertSemester(Semester semester) async {
    insertedSemester = semester;
    return insertResult;
  }

  @override
  Future<int> updateSemester(Semester semester) async {
    updatedSemester = semester;
    return updateResult;
  }

  @override
  Future<int> deleteSemester(int id) async {
    requestedId = id;
    return deleteResult;
  }
}

class _FakeSubjectRepository implements SubjectRepository {
  List<Subject> subjectsResult = [];
  List<Subject> activeSubjectsResult = [];
  Subject? byIdResult;
  Subject? insertedSubject;
  Subject? updatedSubject;
  int? requestedId;
  int? requestedSemesterId;
  int? softDeletedId;
  int insertResult = 1;
  int updateResult = 1;
  int softDeleteResult = 1;

  @override
  Future<List<Subject>> getSubjectsBySemester(int semesterId) async {
    requestedSemesterId = semesterId;
    return subjectsResult;
  }

  @override
  Future<Subject?> getSubjectById(int id) async {
    requestedId = id;
    return byIdResult;
  }

  @override
  Future<List<Subject>> getActiveSubjectsBySemester(int semesterId) async {
    requestedSemesterId = semesterId;
    return activeSubjectsResult;
  }

  @override
  Future<int> insertSubject(Subject subject) async {
    insertedSubject = subject;
    return insertResult;
  }

  @override
  Future<int> updateSubject(Subject subject) async {
    updatedSubject = subject;
    return updateResult;
  }

  @override
  Future<int> softDeleteSubject(int id) async {
    softDeletedId = id;
    return softDeleteResult;
  }
}

Semester _semester({String status = 'active'}) {
  return Semester(
    id: 3,
    name: 'Fall term',
    status: status,
    createdAt: DateTime.utc(2026, 8, 1),
    updatedAt: DateTime.utc(2026, 8, 2),
  );
}

Subject _subject() {
  return Subject(
    id: 11,
    semesterId: 3,
    name: 'Physics',
    color: '#123456',
    priority: 'medium',
    createdAt: DateTime.utc(2026, 8, 1),
    updatedAt: DateTime.utc(2026, 8, 2),
  );
}
