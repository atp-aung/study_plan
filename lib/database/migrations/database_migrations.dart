import 'package:sqflite/sqflite.dart';

typedef DatabaseMigration = Future<void> Function(DatabaseExecutor database);

class DatabaseMigrations {
  const DatabaseMigrations._();

  static final Map<int, DatabaseMigration> _migrations = {
    1: _initializeVersionOne,
    2: _createSemesterAndSubjectTables,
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

  static Future<void> _createSemesterAndSubjectTables(
    DatabaseExecutor database,
  ) async {
    await database.execute('''
      CREATE TABLE semesters (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        status TEXT NOT NULL CHECK (status IN ('active', 'archived')),
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE subjects (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        semester_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        code TEXT,
        color TEXT NOT NULL,
        priority TEXT NOT NULL CHECK (priority IN ('high', 'medium', 'low')),
        description TEXT,
        teacher TEXT,
        deleted_at TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (semester_id) REFERENCES semesters(id) ON DELETE RESTRICT
      )
    ''');
    await database.execute('''
      CREATE UNIQUE INDEX idx_semesters_single_active
      ON semesters(status)
      WHERE status = 'active'
    ''');
    await database.execute('''
      CREATE INDEX idx_subjects_semester_id
      ON subjects(semester_id)
    ''');
    await database.execute('''
      CREATE INDEX idx_subjects_deleted_at
      ON subjects(deleted_at)
    ''');
    await database.execute('''
      CREATE UNIQUE INDEX idx_subjects_active_name
      ON subjects(semester_id, name COLLATE NOCASE)
      WHERE deleted_at IS NULL
    ''');
    await database.execute('''
      CREATE UNIQUE INDEX idx_subjects_active_code
      ON subjects(semester_id, code COLLATE NOCASE)
      WHERE code IS NOT NULL AND deleted_at IS NULL
    ''');
  }
}
