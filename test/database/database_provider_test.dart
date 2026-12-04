import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:study_plan/database/database_helper.dart';
import 'package:study_plan/database/database_provider.dart';

void main() {
  test('database provider initializes lazily and reuses the helper', () async {
    var initializationCount = 0;
    final container = ProviderContainer(
      overrides: [
        databaseHelperProvider.overrideWith(
          (ref) => _FakeDatabaseHelper(() => initializationCount++),
        ),
      ],
    );
    addTearDown(container.dispose);

    expect(initializationCount, 0);

    final database = await container.read(databaseProvider.future);

    expect(database, isA<_FakeDatabase>());
    expect(initializationCount, 1);
    await container.read(databaseProvider.future);
    expect(initializationCount, 1);
  });
}

class _FakeDatabaseHelper extends DatabaseHelper {
  _FakeDatabaseHelper(this.onDatabaseAccess);

  final void Function() onDatabaseAccess;

  @override
  Future<Database> get database async {
    onDatabaseAccess();
    return _FakeDatabase();
  }
}

class _FakeDatabase implements Database {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
