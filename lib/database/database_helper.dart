import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import 'migrations/database_migrations.dart';
import '../core/errors/database_initialization_exception.dart';

class DatabaseHelper {
  static const String databaseName = 'personal_study_planner.db';
  static const int databaseVersion = 1;

  Database? _database;
  Future<Database>? _openingDatabase;

  Future<Database> get database {
    final database = _database;
    if (database != null) {
      return Future.value(database);
    }

    final openingDatabase = _openingDatabase;
    if (openingDatabase != null) {
      return openingDatabase;
    }

    final opening = _openDatabase();
    final sharedOpening = opening.then(
      (database) {
        _database = database;
        return database;
      },
      onError: (Object error, StackTrace stackTrace) {
        _openingDatabase = null;
        Error.throwWithStackTrace(error, stackTrace);
      },
    );
    _openingDatabase = sharedOpening;
    return sharedOpening;
  }

  Future<Database> _openDatabase() async {
    try {
      final documentsDirectory = await getApplicationDocumentsDirectory();
      final databasePath = path.join(documentsDirectory.path, databaseName);

      return await openDatabase(
        databasePath,
        version: databaseVersion,
        onConfigure: _onConfigure,
        onCreate: DatabaseMigrations.onCreate,
        onUpgrade: DatabaseMigrations.onUpgrade,
        onOpen: _onOpen,
      );
    } catch (error, stackTrace) {
      Error.throwWithStackTrace(
        DatabaseInitializationException(databaseName, error),
        stackTrace,
      );
    }
  }

  Future<void> _onConfigure(Database database) async {
    await database.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _onOpen(Database database) async {
    final result = await database.rawQuery('PRAGMA foreign_keys');
    if (result.isEmpty || result.single['foreign_keys'] != 1) {
      throw StateError('SQLite foreign key constraints are not enabled.');
    }
  }

  Future<T> runInTransaction<T>(
    Future<T> Function(Transaction transaction) action,
  ) async {
    final database = await this.database;
    return database.transaction(action);
  }

  Future<void> close() async {
    final openingDatabase = _openingDatabase;
    final database =
        _database ?? (openingDatabase == null ? null : await openingDatabase);
    if (database == null) {
      return;
    }

    await database.close();
    _database = null;
    _openingDatabase = null;
  }
}
