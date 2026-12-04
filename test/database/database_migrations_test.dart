import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:study_plan/database/migrations/database_migrations.dart';

void main() {
  test('version 1 migration creates no application tables', () async {
    final database = _RecordingDatabaseExecutor();

    await DatabaseMigrations.onCreate(database, 1);

    expect(database.invocations, isEmpty);
  });

  test('requires a migration for each future version', () async {
    final database = _RecordingDatabaseExecutor();

    await expectLater(
      DatabaseMigrations.onUpgrade(database, 1, 2),
      throwsA(isA<StateError>()),
    );
  });
}

class _RecordingDatabaseExecutor implements DatabaseExecutor {
  final List<Invocation> invocations = [];

  @override
  dynamic noSuchMethod(Invocation invocation) {
    invocations.add(invocation);
    return null;
  }
}
