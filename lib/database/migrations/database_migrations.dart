import 'package:sqflite/sqflite.dart';

typedef DatabaseMigration = Future<void> Function(DatabaseExecutor database);

class DatabaseMigrations {
  const DatabaseMigrations._();

  static final Map<int, DatabaseMigration> _migrations = {
    1: _initializeVersionOne,
  };

  static Future<void> onCreate(DatabaseExecutor database, int version) {
    return migrate(database, 0, version);
  }

  static Future<void> onUpgrade(
    DatabaseExecutor database,
    int oldVersion,
    int newVersion,
  ) {
    return migrate(database, oldVersion, newVersion);
  }

  static Future<void> migrate(
    DatabaseExecutor database,
    int fromVersion,
    int toVersion,
  ) async {
    for (var version = fromVersion + 1; version <= toVersion; version++) {
      final migration = _migrations[version];
      if (migration == null) {
        throw StateError(
          'No database migration registered for version $version.',
        );
      }
      await migration(database);
    }
  }

  static Future<void> _initializeVersionOne(DatabaseExecutor database) async {}
}
