import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:study_plan/features/semester/domain/entities/semester.dart';
import 'package:study_plan/features/semester/data/datasources/semester_local_data_source.dart';
import 'package:study_plan/features/semester/data/models/semester_model.dart';
import 'package:study_plan/features/semester/data/repositories/semester_repository_impl.dart';
import 'package:study_plan/features/subject/data/datasources/subject_local_data_source.dart';
import 'package:study_plan/features/subject/data/models/subject_model.dart';
import 'package:study_plan/features/subject/data/repositories/subject_repository_impl.dart';
import 'package:study_plan/features/subject/domain/entities/subject.dart';

void main() {
  group('SemesterModel', () {
    test('maps every SQLite column in both directions', () {
      final row = _semesterRow();

      final model = SemesterModel.fromMap(row);

      expect(model.id, 4);
      expect(model.name, 'Autumn term');
      expect(model.status, 'active');
      expect(model.academicYear, '2026-27');
      expect(model.startDate, '2026-09-01');
      expect(model.endDate, '2027-01-31');
      expect(model.toMap(), row);
    });

    test('keeps nullable date fields null', () {
      final row = _semesterRow()
        ..['academic_year'] = null
        ..['start_date'] = null
        ..['end_date'] = null;

      final model = SemesterModel.fromMap(row);

      expect(model.academicYear, isNull);
      expect(model.startDate, isNull);
      expect(model.endDate, isNull);
      expect(model.toMap(), row);
    });

    test('converts domain dates using date-only values', () {
      final entity = Semester(
        id: 4,
        name: 'Autumn term',
        status: 'active',
        startDate: DateTime(2026, 9, 1, 15),
        endDate: DateTime(2027, 1, 31, 18),
        createdAt: DateTime.utc(2026, 8, 1),
        updatedAt: DateTime.utc(2026, 8, 2),
      );

      final model = SemesterModel.fromEntity(entity);
      final mappedEntity = model.toEntity();

      expect(model.startDate, '2026-09-01');
      expect(model.endDate, '2027-01-31');
      expect(mappedEntity.startDate, DateTime.utc(2026, 9, 1));
      expect(mappedEntity.endDate, DateTime.utc(2027, 1, 31));
      expect(mappedEntity.academicYear, isNull);
    });
  });

  group('SemesterLocalDataSource', () {
    test(
      'gets all, by ID, and active semesters with parameterized queries',
      () async {
        final database = _RecordingDatabase();
        final dataSource = SemesterLocalDataSource(database);
        database.rows = [_semesterRow()];

        expect(await dataSource.getAllSemesters(), hasLength(1));
        expect(database.calls.last.memberName, #query);
        expect(database.calls.last.positionalArguments.single, 'semesters');
        expect(database.calls.last.namedArguments[#orderBy], 'id ASC');

        expect(await dataSource.getSemesterById(4), isA<SemesterModel>());
        expect(database.calls.last.namedArguments[#where], 'id = ?');
        expect(database.calls.last.namedArguments[#whereArgs], [4]);

        expect(await dataSource.getActiveSemester(), isA<SemesterModel>());
        expect(database.calls.last.namedArguments[#where], 'status = ?');
        expect(database.calls.last.namedArguments[#whereArgs], ['active']);
      },
    );

    test('inserts, updates, and deletes through the shared database', () async {
      final database = _RecordingDatabase()..insertedId = 12;
      final dataSource = SemesterLocalDataSource(database);
      final semester = _semesterModel(id: 12);

      expect(await dataSource.insertSemester(semester), 12);
      expect(database.calls.last.memberName, #insert);
      expect(database.calls.last.positionalArguments.first, 'semesters');
      expect(
        (database.calls.last.positionalArguments[1] as Map<String, Object?>)
            .containsKey('id'),
        isFalse,
      );

      expect(await dataSource.updateSemester(semester), 1);
      expect(database.calls.last.memberName, #update);
      expect(database.calls.last.namedArguments[#where], 'id = ?');
      expect(database.calls.last.namedArguments[#whereArgs], [12]);

      expect(await dataSource.deleteSemester(12), 1);
      expect(database.calls.last.memberName, #delete);
      expect(database.calls.last.namedArguments[#whereArgs], [12]);
    });

    test('rejects updating a model without an ID', () {
      final dataSource = SemesterLocalDataSource(_RecordingDatabase());

      expect(
        () => dataSource.updateSemester(_semesterModel()),
        throwsArgumentError,
      );
    });

    test('does not swallow database errors', () async {
      final database = _RecordingDatabase()
        ..error = StateError('constraint failed');
      final dataSource = SemesterLocalDataSource(database);

      await expectLater(
        dataSource.insertSemester(_semesterModel()),
        throwsStateError,
      );
    });
  });

  group('SemesterRepositoryImpl', () {
    test('delegates reads to its local data source', () async {
      final database = _RecordingDatabase()..rows = [_semesterRow()];
      final repository = SemesterRepositoryImpl(
        SemesterLocalDataSource(database),
      );

      expect(await repository.getActiveSemester(), isA<Semester>());
      expect(database.calls.single.memberName, #query);
    });

    test('maps domain values to the local data model on writes', () async {
      final database = _RecordingDatabase();
      final repository = SemesterRepositoryImpl(
        SemesterLocalDataSource(database),
      );
      final semester = _semesterDomain();

      await repository.insertSemester(semester);

      final values =
          database.calls.single.positionalArguments[1] as Map<String, Object?>;
      expect(values['start_date'], '2026-09-01');
      expect(values['end_date'], '2027-01-31');
      expect(values['academic_year'], '2026-27');
      expect(values.containsKey('id'), isFalse);
    });
  });

  group('SubjectModel', () {
    test('maps every SQLite column in both directions', () {
      final row = _subjectRow();

      final model = SubjectModel.fromMap(row);

      expect(model.id, 8);
      expect(model.semesterId, 4);
      expect(model.name, 'Mathematics');
      expect(model.code, 'MATH');
      expect(model.color, '#334455');
      expect(model.priority, 'high');
      expect(model.description, 'Core course');
      expect(model.teacher, 'A. Teacher');
      expect(model.deletedAt, isNull);
      expect(model.toMap(), row);
    });

    test('converts entities and preserves nullable fields', () {
      final entity = Subject(
        id: 8,
        semesterId: 4,
        name: 'Mathematics',
        code: null,
        color: '#334455',
        priority: 'high',
        description: null,
        teacher: null,
        deletedAt: null,
        createdAt: DateTime.utc(2026, 8, 2),
        updatedAt: DateTime.utc(2026, 8, 3),
      );

      final model = SubjectModel.fromEntity(entity);
      final mappedEntity = model.toEntity();

      expect(model.code, isNull);
      expect(model.description, isNull);
      expect(model.teacher, isNull);
      expect(model.deletedAt, isNull);
      expect(mappedEntity, entity);
    });
  });

  group('SubjectLocalDataSource', () {
    test('gets all semester subjects, including soft-deleted ones', () async {
      final database = _RecordingDatabase()
        ..rows = [
          _subjectRow(),
          _subjectRow()
            ..['id'] = 9
            ..['deleted_at'] = '2026-10-01T10:00:00Z',
        ];
      final dataSource = SubjectLocalDataSource(database);

      final subjects = await dataSource.getSubjectsBySemester(4);

      expect(subjects, hasLength(2));
      expect(subjects.last.deletedAt, isNotNull);
      expect(database.calls.single.namedArguments[#where], 'semester_id = ?');
      expect(database.calls.single.namedArguments[#whereArgs], [4]);
    });

    test('active semester query excludes soft-deleted subjects', () async {
      final database = _RecordingDatabase()..rows = [_subjectRow()];
      final dataSource = SubjectLocalDataSource(database);

      expect(await dataSource.getActiveSubjectsBySemester(4), hasLength(1));
      expect(
        database.calls.single.namedArguments[#where],
        'semester_id = ? AND deleted_at IS NULL',
      );
      expect(database.calls.single.namedArguments[#whereArgs], [4]);
    });

    test('gets a subject by ID', () async {
      final database = _RecordingDatabase()..rows = [_subjectRow()];
      final dataSource = SubjectLocalDataSource(database);

      expect(await dataSource.getSubjectById(8), isA<SubjectModel>());
      expect(database.calls.single.namedArguments[#where], 'id = ?');
      expect(database.calls.single.namedArguments[#whereArgs], [8]);
    });

    test('inserts and updates without writing the primary key', () async {
      final database = _RecordingDatabase()..insertedId = 15;
      final dataSource = SubjectLocalDataSource(database);
      final subject = _subjectModel(id: 15);

      expect(await dataSource.insertSubject(subject), 15);
      expect(database.calls.last.memberName, #insert);
      expect(
        (database.calls.last.positionalArguments[1] as Map<String, Object?>)
            .containsKey('id'),
        isFalse,
      );

      expect(await dataSource.updateSubject(subject), 1);
      expect(database.calls.last.memberName, #update);
      expect(database.calls.last.namedArguments[#where], 'id = ?');
      expect(database.calls.last.namedArguments[#whereArgs], [15]);
    });

    test(
      'soft deletion updates deleted_at and updated_at, never deletes',
      () async {
        final database = _RecordingDatabase();
        final dataSource = SubjectLocalDataSource(database);

        expect(await dataSource.softDeleteSubject(8), 1);

        final call = database.calls.single;
        expect(call.memberName, #update);
        expect(call.positionalArguments.first, 'subjects');
        final values = call.positionalArguments[1] as Map<String, Object?>;
        expect(values['deleted_at'], isA<String>());
        expect(DateTime.parse(values['deleted_at']! as String).isUtc, isTrue);
        expect(values['updated_at'], values['deleted_at']);
        expect(call.namedArguments[#where], 'id = ? AND deleted_at IS NULL');
        expect(call.namedArguments[#whereArgs], [8]);
      },
    );

    test('does not swallow database constraint errors', () async {
      final database = _RecordingDatabase()
        ..error = StateError('foreign key constraint failed');
      final dataSource = SubjectLocalDataSource(database);

      await expectLater(
        dataSource.insertSubject(_subjectModel()),
        throwsStateError,
      );
    });
  });

  group('SubjectRepositoryImpl', () {
    test('delegates active subject reads to its local data source', () async {
      final database = _RecordingDatabase()..rows = [_subjectRow()];
      final repository = SubjectRepositoryImpl(
        SubjectLocalDataSource(database),
      );

      expect(await repository.getActiveSubjectsBySemester(4), hasLength(1));
      expect(database.calls.single.memberName, #query);
      expect(
        database.calls.single.namedArguments[#where],
        'semester_id = ? AND deleted_at IS NULL',
      );
    });

    test('maps domain values to the local data model on writes', () async {
      final database = _RecordingDatabase();
      final repository = SubjectRepositoryImpl(
        SubjectLocalDataSource(database),
      );
      final subject = _subjectDomain();

      await repository.insertSubject(subject);

      final values =
          database.calls.single.positionalArguments[1] as Map<String, Object?>;
      expect(values['semester_id'], 4);
      expect(values['deleted_at'], '2026-08-03T00:00:00.000Z');
      expect(values.containsKey('id'), isFalse);
    });
  });
}

class _RecordingDatabase implements Database {
  final List<Invocation> calls = [];
  List<Map<String, Object?>> rows = [];
  int insertedId = 1;
  int changedRows = 1;
  Object? error;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    calls.add(invocation);

    final error = this.error;
    if (error != null) {
      if (invocation.memberName == #query) {
        return Future<List<Map<String, Object?>>>.error(error);
      }
      if (invocation.memberName == #insert ||
          invocation.memberName == #update ||
          invocation.memberName == #delete) {
        return Future<int>.error(error);
      }
    }

    switch (invocation.memberName) {
      case #query:
        return Future<List<Map<String, Object?>>>.value(rows);
      case #insert:
        return Future<int>.value(insertedId);
      case #update:
      case #delete:
        return Future<int>.value(changedRows);
      default:
        return super.noSuchMethod(invocation);
    }
  }
}

Map<String, Object?> _semesterRow() {
  return {
    'id': 4,
    'name': 'Autumn term',
    'status': 'active',
    'academic_year': '2026-27',
    'start_date': '2026-09-01',
    'end_date': '2027-01-31',
    'created_at': '2026-08-01T00:00:00Z',
    'updated_at': '2026-08-01T00:00:00Z',
  };
}

SemesterModel _semesterModel({int? id}) {
  return SemesterModel(
    id: id,
    name: 'Autumn term',
    status: 'active',
    academicYear: '2026-27',
    startDate: '2026-09-01',
    endDate: '2027-01-31',
    createdAt: '2026-08-01T00:00:00Z',
    updatedAt: '2026-08-01T00:00:00Z',
  );
}

Map<String, Object?> _subjectRow() {
  return {
    'id': 8,
    'semester_id': 4,
    'name': 'Mathematics',
    'code': 'MATH',
    'color': '#334455',
    'priority': 'high',
    'description': 'Core course',
    'teacher': 'A. Teacher',
    'deleted_at': null,
    'created_at': '2026-08-02T00:00:00Z',
    'updated_at': '2026-08-02T00:00:00Z',
  };
}

SubjectModel _subjectModel({int? id}) {
  return SubjectModel(
    id: id,
    semesterId: 4,
    name: 'Mathematics',
    code: 'MATH',
    color: '#334455',
    priority: 'high',
    description: 'Core course',
    teacher: 'A. Teacher',
    createdAt: '2026-08-02T00:00:00Z',
    updatedAt: '2026-08-02T00:00:00Z',
  );
}

Semester _semesterDomain() {
  return Semester(
    id: 4,
    name: 'Autumn term',
    status: 'active',
    academicYear: '2026-27',
    startDate: DateTime.utc(2026, 9, 1),
    endDate: DateTime.utc(2027, 1, 31),
    createdAt: DateTime.utc(2026, 8, 1),
    updatedAt: DateTime.utc(2026, 8, 1),
  );
}

Subject _subjectDomain() {
  return Subject(
    id: 8,
    semesterId: 4,
    name: 'Mathematics',
    code: 'MATH',
    color: '#334455',
    priority: 'high',
    description: 'Core course',
    teacher: 'A. Teacher',
    deletedAt: DateTime.utc(2026, 8, 3),
    createdAt: DateTime.utc(2026, 8, 2),
    updatedAt: DateTime.utc(2026, 8, 3),
  );
}
