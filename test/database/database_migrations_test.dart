import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:study_plan/database/migrations/database_migrations.dart';

void main() {
  test('version 1 migration creates no application tables', () async {
    final database = _RecordingDatabaseExecutor();

    await DatabaseMigrations.onCreate(database, 1);

    expect(database.statements, isEmpty);
  });

  test('version 2 creates semester and subject tables and indexes', () async {
    final database = _RecordingDatabaseExecutor();

    await DatabaseMigrations.onCreate(database, 2);

    final statements = database.statements;
    expect(statements, hasLength(7));
    expect(statements[0], contains('CREATE TABLE semesters'));
    expect(statements[0], contains("CHECK (status IN ('active', 'archived'))"));
    expect(statements[1], contains('CREATE TABLE subjects'));
    expect(statements[1], contains('ON DELETE RESTRICT'));
    expect(
      statements[1],
      contains("CHECK (priority IN ('high', 'medium', 'low'))"),
    );
    expect(
      statements.where((statement) => statement.contains('CREATE UNIQUE INDEX')),
      hasLength(3),
    );
    expect(statements[2], contains('ON semesters(status)'));
    expect(statements[2], contains("WHERE status = 'active'"));
    expect(statements[3], contains('ON subjects(semester_id)'));
    expect(statements[4], contains('ON subjects(deleted_at)'));
    expect(statements[5], contains('name COLLATE NOCASE'));
    expect(statements[5], contains('WHERE deleted_at IS NULL'));
    expect(statements[6], contains('code COLLATE NOCASE'));
    expect(
      statements[6],
      contains('WHERE code IS NOT NULL AND deleted_at IS NULL'),
    );
  });

  test('version 1 databases upgrade by applying version 2 migration', () async {
    final database = _RecordingDatabaseExecutor();

    await DatabaseMigrations.onUpgrade(database, 1, 2);

    expect(database.statements, hasLength(7));
    expect(database.statements.first, contains('CREATE TABLE semesters'));
  });

  test('requires a migration for each future version', () async {
    final database = _RecordingDatabaseExecutor();

    await expectLater(
      DatabaseMigrations.onUpgrade(database, 2, 3),
      throwsA(isA<StateError>()),
    );
  });
}

class _RecordingDatabaseExecutor implements DatabaseExecutor {
  final List<String> statements = [];

  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) async {
    statements.add(sql);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
