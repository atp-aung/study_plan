import 'package:sqflite/sqflite.dart';

typedef DatabaseMigration = Future<void> Function(DatabaseExecutor database);

class DatabaseMigrations {
  const DatabaseMigrations._();

  static final Map<int, DatabaseMigration> _migrations = {
    1: _initializeVersionOne,
    2: _createSemesterAndSubjectTables,
    3: _createStudyTasksTable,
    4: _createTimerSessionsTable,
    5: _createClassScheduleTables,
    6: _requireModifiedExceptionSubject,
    7: _createDailyActivityTables,
    8: _createStudyPlanTables,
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

  static Future<void> _createStudyTasksTable(DatabaseExecutor database) async {
    await database.execute('''
      CREATE UNIQUE INDEX idx_subjects_id_semester_id
      ON subjects(id, semester_id)
    ''');
    await database.execute('''
      CREATE TABLE study_tasks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        semester_id INTEGER NOT NULL,
        subject_id INTEGER NOT NULL,
        title TEXT NOT NULL CHECK (length(title) > 0),
        description TEXT CHECK (description IS NULL OR length(description) <= 500),
        due_date TEXT CHECK (
          due_date IS NULL OR (
            length(due_date) = 10
            AND due_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
            AND date(due_date, '+0 days') IS NOT NULL
            AND date(due_date, '+0 days') = due_date
          )
        ),
        priority TEXT NOT NULL CHECK (priority IN ('high', 'medium', 'low')),
        estimated_minutes INTEGER NOT NULL CHECK (estimated_minutes > 0),
        status TEXT NOT NULL CHECK (
          status IN ('pending', 'in_progress', 'completed')
        ),
        deleted_at TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (subject_id, semester_id)
          REFERENCES subjects(id, semester_id) ON DELETE RESTRICT
      )
    ''');
    await database.execute('''
      CREATE INDEX idx_study_tasks_semester_id
      ON study_tasks(semester_id)
    ''');
    await database.execute('''
      CREATE INDEX idx_study_tasks_subject_semester
      ON study_tasks(subject_id, semester_id)
    ''');
    await database.execute('''
      CREATE INDEX idx_study_tasks_status
      ON study_tasks(status)
    ''');
    await database.execute('''
      CREATE INDEX idx_study_tasks_due_date
      ON study_tasks(due_date)
    ''');
    await database.execute('''
      CREATE INDEX idx_study_tasks_deleted_at
      ON study_tasks(deleted_at)
    ''');
  }

  static Future<void> _createTimerSessionsTable(
    DatabaseExecutor database,
  ) async {
    await database.execute('''
      CREATE UNIQUE INDEX idx_study_tasks_id_subject_semester
      ON study_tasks(id, subject_id, semester_id)
    ''');
    await database.execute('''
      CREATE TABLE timer_sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        study_task_id INTEGER NOT NULL,
        subject_id INTEGER NOT NULL,
        semester_id INTEGER NOT NULL,
        timer_type TEXT NOT NULL CHECK (timer_type IN ('stopwatch', 'pomodoro')),
        started_at TEXT NOT NULL,
        ended_at TEXT,
        actual_study_seconds INTEGER NOT NULL CHECK (actual_study_seconds >= 0),
        actual_break_seconds INTEGER NOT NULL CHECK (actual_break_seconds >= 0),
        session_status TEXT NOT NULL CHECK (
          session_status IN ('completed', 'interrupted', 'cancelled')
        ),
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (study_task_id, subject_id, semester_id)
          REFERENCES study_tasks(id, subject_id, semester_id) ON DELETE RESTRICT
      )
    ''');
    await database.execute('''
      CREATE INDEX idx_timer_sessions_task_subject_semester
      ON timer_sessions(study_task_id, subject_id, semester_id)
    ''');
    await database.execute('''
      CREATE INDEX idx_timer_sessions_subject_id
      ON timer_sessions(subject_id)
    ''');
    await database.execute('''
      CREATE INDEX idx_timer_sessions_semester_id
      ON timer_sessions(semester_id)
    ''');
    await database.execute('''
      CREATE INDEX idx_timer_sessions_started_at
      ON timer_sessions(started_at)
    ''');
    await database.execute('''
      CREATE INDEX idx_timer_sessions_session_status
      ON timer_sessions(session_status)
    ''');
  }

  static Future<void> _createClassScheduleTables(
    DatabaseExecutor database,
  ) async {
    await database.execute('''
      ALTER TABLE semesters ADD COLUMN academic_year TEXT
    ''');
    // Validate start_date <= end_date in the app; ALTER TABLE cannot add this cross-column CHECK.
    await database.execute('''
      ALTER TABLE semesters ADD COLUMN start_date TEXT CHECK (
        start_date IS NULL OR (
          length(start_date) = 10
          AND start_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
          AND date(start_date, '+0 days') IS NOT NULL
          AND date(start_date, '+0 days') = start_date
        )
      )
    ''');
    await database.execute('''
      ALTER TABLE semesters ADD COLUMN end_date TEXT CHECK (
        end_date IS NULL OR (
          length(end_date) = 10
          AND end_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
          AND date(end_date, '+0 days') IS NOT NULL
          AND date(end_date, '+0 days') = end_date
        )
      )
    ''');
    await database.execute('''
      CREATE TABLE class_schedules (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        semester_id INTEGER NOT NULL,
        subject_id INTEGER NOT NULL,
        day_of_week INTEGER NOT NULL CHECK (day_of_week BETWEEN 1 AND 7),
        start_time TEXT NOT NULL CHECK (
          length(start_time) = 5
          AND start_time GLOB '[0-2][0-9]:[0-5][0-9]'
          AND substr(start_time, 1, 2) BETWEEN '00' AND '23'
        ),
        end_time TEXT NOT NULL CHECK (
          length(end_time) = 5
          AND end_time GLOB '[0-2][0-9]:[0-5][0-9]'
          AND substr(end_time, 1, 2) BETWEEN '00' AND '23'
          AND end_time > start_time
        ),
        effective_from TEXT NOT NULL CHECK (
          length(effective_from) = 10
          AND effective_from GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
          AND date(effective_from, '+0 days') IS NOT NULL
          AND date(effective_from, '+0 days') = effective_from
        ),
        effective_until TEXT CHECK (
          effective_until IS NULL OR (
            length(effective_until) = 10
            AND effective_until GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
            AND date(effective_until, '+0 days') IS NOT NULL
            AND date(effective_until, '+0 days') = effective_until
            AND effective_until >= effective_from
          )
        ),
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (subject_id, semester_id)
          REFERENCES subjects(id, semester_id) ON DELETE RESTRICT
      )
    ''');
    await database.execute('''
      CREATE INDEX idx_class_schedules_semester_id
      ON class_schedules(semester_id)
    ''');
    await database.execute('''
      CREATE INDEX idx_class_schedules_subject_semester
      ON class_schedules(subject_id, semester_id)
    ''');
    await database.execute('''
      CREATE INDEX idx_class_schedules_day_of_week
      ON class_schedules(day_of_week)
    ''');
    await database.execute('''
      CREATE INDEX idx_class_schedules_effective_range
      ON class_schedules(effective_from, effective_until)
    ''');
    await database.execute('''
      CREATE UNIQUE INDEX idx_class_schedules_id_semester
      ON class_schedules(id, semester_id)
    ''');
    await database.execute('''
      CREATE TABLE class_schedule_exceptions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        semester_id INTEGER NOT NULL,
        original_schedule_id INTEGER,
        original_date TEXT CHECK (
          original_date IS NULL OR (
            length(original_date) = 10
            AND original_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
            AND date(original_date, '+0 days') IS NOT NULL
            AND date(original_date, '+0 days') = original_date
          )
        ),
        exception_date TEXT NOT NULL CHECK (
          length(exception_date) = 10
          AND exception_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
          AND date(exception_date, '+0 days') IS NOT NULL
          AND date(exception_date, '+0 days') = exception_date
        ),
        exception_type TEXT NOT NULL CHECK (
          exception_type IN ('cancelled', 'modified', 'replacement', 'extra')
        ),
        subject_id INTEGER,
        start_time TEXT CHECK (
          start_time IS NULL OR (
            length(start_time) = 5
            AND start_time GLOB '[0-2][0-9]:[0-5][0-9]'
            AND substr(start_time, 1, 2) BETWEEN '00' AND '23'
          )
        ),
        end_time TEXT CHECK (
          end_time IS NULL OR (
            length(end_time) = 5
            AND end_time GLOB '[0-2][0-9]:[0-5][0-9]'
            AND substr(end_time, 1, 2) BETWEEN '00' AND '23'
          )
        ),
        title TEXT,
        description TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        CHECK (
          (start_time IS NULL OR end_time IS NULL OR end_time > start_time)
          AND (
            (
              exception_type = 'cancelled'
              AND original_schedule_id IS NOT NULL
              AND original_date IS NOT NULL
              AND exception_date = original_date
            )
            OR (
              exception_type = 'modified'
              AND original_schedule_id IS NOT NULL
              AND original_date IS NOT NULL
              AND exception_date = original_date
              AND start_time IS NOT NULL
              AND end_time IS NOT NULL
            )
            OR (
              exception_type = 'replacement'
              AND original_schedule_id IS NOT NULL
              AND original_date IS NOT NULL
              AND subject_id IS NOT NULL
              AND start_time IS NOT NULL
              AND end_time IS NOT NULL
            )
            OR (
              exception_type = 'extra'
              AND original_schedule_id IS NULL
              AND original_date IS NULL
              AND subject_id IS NOT NULL
              AND start_time IS NOT NULL
              AND end_time IS NOT NULL
            )
          )
        ),
        FOREIGN KEY (original_schedule_id, semester_id)
          REFERENCES class_schedules(id, semester_id) ON DELETE RESTRICT,
        FOREIGN KEY (subject_id, semester_id)
          REFERENCES subjects(id, semester_id) ON DELETE RESTRICT
      )
    ''');
    await database.execute('''
      CREATE INDEX idx_class_schedule_exceptions_semester_date
      ON class_schedule_exceptions(semester_id, exception_date)
    ''');
    await database.execute('''
      CREATE INDEX idx_class_schedule_exceptions_schedule_semester
      ON class_schedule_exceptions(original_schedule_id, semester_id)
    ''');
    await database.execute('''
      CREATE INDEX idx_class_schedule_exceptions_subject_semester
      ON class_schedule_exceptions(subject_id, semester_id)
    ''');
  }

  static Future<void> _requireModifiedExceptionSubject(
    DatabaseExecutor database,
  ) async {
    await database.execute('''
      CREATE TABLE class_schedule_exceptions_v6 (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        semester_id INTEGER NOT NULL,
        original_schedule_id INTEGER,
        original_date TEXT CHECK (
          original_date IS NULL OR (
            length(original_date) = 10
            AND original_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
            AND date(original_date, '+0 days') IS NOT NULL
            AND date(original_date, '+0 days') = original_date
          )
        ),
        exception_date TEXT NOT NULL CHECK (
          length(exception_date) = 10
          AND exception_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
          AND date(exception_date, '+0 days') IS NOT NULL
          AND date(exception_date, '+0 days') = exception_date
        ),
        exception_type TEXT NOT NULL CHECK (
          exception_type IN ('cancelled', 'modified', 'replacement', 'extra')
        ),
        subject_id INTEGER,
        start_time TEXT CHECK (
          start_time IS NULL OR (
            length(start_time) = 5
            AND start_time GLOB '[0-2][0-9]:[0-5][0-9]'
            AND substr(start_time, 1, 2) BETWEEN '00' AND '23'
          )
        ),
        end_time TEXT CHECK (
          end_time IS NULL OR (
            length(end_time) = 5
            AND end_time GLOB '[0-2][0-9]:[0-5][0-9]'
            AND substr(end_time, 1, 2) BETWEEN '00' AND '23'
          )
        ),
        title TEXT,
        description TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        CHECK (
          (start_time IS NULL OR end_time IS NULL OR end_time > start_time)
          AND (
            (
              exception_type = 'cancelled'
              AND original_schedule_id IS NOT NULL
              AND original_date IS NOT NULL
              AND exception_date = original_date
            )
            OR (
              exception_type = 'modified'
              AND original_schedule_id IS NOT NULL
              AND original_date IS NOT NULL
              AND exception_date = original_date
              AND subject_id IS NOT NULL
              AND start_time IS NOT NULL
              AND end_time IS NOT NULL
            )
            OR (
              exception_type = 'replacement'
              AND original_schedule_id IS NOT NULL
              AND original_date IS NOT NULL
              AND subject_id IS NOT NULL
              AND start_time IS NOT NULL
              AND end_time IS NOT NULL
            )
            OR (
              exception_type = 'extra'
              AND original_schedule_id IS NULL
              AND original_date IS NULL
              AND subject_id IS NOT NULL
              AND start_time IS NOT NULL
              AND end_time IS NOT NULL
            )
          )
        ),
        FOREIGN KEY (original_schedule_id, semester_id)
          REFERENCES class_schedules(id, semester_id) ON DELETE RESTRICT,
        FOREIGN KEY (subject_id, semester_id)
          REFERENCES subjects(id, semester_id) ON DELETE RESTRICT
      )
    ''');
    // Older modified rows used NULL subject_id for the schedule's existing subject.
    await database.execute('''
      INSERT INTO class_schedule_exceptions_v6 (
        id,
        semester_id,
        original_schedule_id,
        original_date,
        exception_date,
        exception_type,
        subject_id,
        start_time,
        end_time,
        title,
        description,
        created_at,
        updated_at
      )
      SELECT
        id,
        semester_id,
        original_schedule_id,
        original_date,
        exception_date,
        exception_type,
        CASE
          WHEN exception_type = 'modified' THEN COALESCE(
            subject_id,
            (
              SELECT subject_id
              FROM class_schedules
              WHERE id = class_schedule_exceptions.original_schedule_id
                AND semester_id = class_schedule_exceptions.semester_id
            )
          )
          ELSE subject_id
        END,
        start_time,
        end_time,
        title,
        description,
        created_at,
        updated_at
      FROM class_schedule_exceptions
    ''');
    await database.execute('DROP TABLE class_schedule_exceptions');
    await database.execute('''
      ALTER TABLE class_schedule_exceptions_v6
      RENAME TO class_schedule_exceptions
    ''');
    await database.execute('''
      CREATE INDEX idx_class_schedule_exceptions_semester_date
      ON class_schedule_exceptions(semester_id, exception_date)
    ''');
    await database.execute('''
      CREATE INDEX idx_class_schedule_exceptions_schedule_semester
      ON class_schedule_exceptions(original_schedule_id, semester_id)
    ''');
    await database.execute('''
      CREATE INDEX idx_class_schedule_exceptions_subject_semester
      ON class_schedule_exceptions(subject_id, semester_id)
    ''');
  }

  static Future<void> _createDailyActivityTables(
    DatabaseExecutor database,
  ) async {
    await database.execute('''
      CREATE TABLE daily_activities (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        semester_id INTEGER,
        title TEXT NOT NULL,
        category TEXT NOT NULL CHECK (
          category IN (
            'sleep', 'meal', 'commute', 'hygiene', 'rest', 'personal', 'other'
          )
        ),
        recurrence_type TEXT NOT NULL CHECK (recurrence_type IN ('daily', 'weekly')),
        start_time TEXT NOT NULL CHECK (
          length(start_time) = 5
          AND start_time GLOB '[0-2][0-9]:[0-5][0-9]'
          AND substr(start_time, 1, 2) BETWEEN '00' AND '23'
        ),
        end_time TEXT NOT NULL CHECK (
          length(end_time) = 5
          AND end_time GLOB '[0-2][0-9]:[0-5][0-9]'
          AND substr(end_time, 1, 2) BETWEEN '00' AND '23'
        ),
        start_date TEXT NOT NULL CHECK (
          length(start_date) = 10
          AND start_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
          AND date(start_date, '+0 days') IS NOT NULL
          AND date(start_date, '+0 days') = start_date
        ),
        end_date TEXT CHECK (
          end_date IS NULL OR (
            length(end_date) = 10
            AND end_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
            AND date(end_date, '+0 days') IS NOT NULL
            AND date(end_date, '+0 days') = end_date
            AND end_date >= start_date
          )
        ),
        is_flexible INTEGER NOT NULL DEFAULT 0 CHECK (is_flexible IN (0, 1)),
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        CHECK (end_time > start_time),
        FOREIGN KEY (semester_id) REFERENCES semesters(id) ON DELETE RESTRICT
      )
    ''');
    // Weekly activities need at least one weekday row; validate this cross-table rule in the app.
    await database.execute('''
      CREATE TABLE daily_activity_weekdays (
        daily_activity_id INTEGER NOT NULL,
        day_of_week INTEGER NOT NULL CHECK (day_of_week BETWEEN 1 AND 7),
        PRIMARY KEY (daily_activity_id, day_of_week),
        FOREIGN KEY (daily_activity_id)
          REFERENCES daily_activities(id) ON DELETE CASCADE
      )
    ''');
    await database.execute('''
      CREATE TABLE daily_activity_exceptions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        daily_activity_id INTEGER NOT NULL,
        exception_date TEXT NOT NULL CHECK (
          length(exception_date) = 10
          AND exception_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
          AND date(exception_date, '+0 days') IS NOT NULL
          AND date(exception_date, '+0 days') = exception_date
        ),
        exception_type TEXT NOT NULL CHECK (
          exception_type IN ('cancelled', 'modified', 'extra')
        ),
        title TEXT,
        category TEXT CHECK (
          category IS NULL OR category IN (
            'sleep', 'meal', 'commute', 'hygiene', 'rest', 'personal', 'other'
          )
        ),
        start_time TEXT CHECK (
          start_time IS NULL OR (
            length(start_time) = 5
            AND start_time GLOB '[0-2][0-9]:[0-5][0-9]'
            AND substr(start_time, 1, 2) BETWEEN '00' AND '23'
          )
        ),
        end_time TEXT CHECK (
          end_time IS NULL OR (
            length(end_time) = 5
            AND end_time GLOB '[0-2][0-9]:[0-5][0-9]'
            AND substr(end_time, 1, 2) BETWEEN '00' AND '23'
          )
        ),
        is_flexible INTEGER CHECK (
          is_flexible IS NULL OR is_flexible IN (0, 1)
        ),
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        CHECK (
          (start_time IS NULL OR end_time IS NULL OR end_time > start_time)
          AND (
            exception_type = 'cancelled'
            OR (
              exception_type IN ('modified', 'extra')
              AND title IS NOT NULL
              AND category IS NOT NULL
              AND start_time IS NOT NULL
              AND end_time IS NOT NULL
              AND is_flexible IS NOT NULL
            )
          )
        ),
        FOREIGN KEY (daily_activity_id)
          REFERENCES daily_activities(id) ON DELETE RESTRICT
      )
    ''');
    await database.execute('''
      CREATE INDEX idx_daily_activities_semester_id
      ON daily_activities(semester_id)
    ''');
    await database.execute('''
      CREATE INDEX idx_daily_activities_recurrence_type
      ON daily_activities(recurrence_type)
    ''');
    await database.execute('''
      CREATE INDEX idx_daily_activities_date_range
      ON daily_activities(start_date, end_date)
    ''');
    await database.execute('''
      CREATE INDEX idx_daily_activity_weekdays_day_of_week
      ON daily_activity_weekdays(day_of_week)
    ''');
    await database.execute('''
      CREATE INDEX idx_daily_activity_exceptions_activity_date
      ON daily_activity_exceptions(daily_activity_id, exception_date)
    ''');
    await database.execute('''
      CREATE INDEX idx_daily_activity_exceptions_exception_date
      ON daily_activity_exceptions(exception_date)
    ''');
  }

  static Future<void> _createStudyPlanTables(DatabaseExecutor database) async {
    await database.execute('''
      CREATE TABLE study_plans (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        semester_id INTEGER NOT NULL,
        plan_type TEXT NOT NULL CHECK (plan_type IN ('weekly', 'daily')),
        parent_plan_id INTEGER,
        start_date TEXT NOT NULL CHECK (
          length(start_date) = 10
          AND start_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
          AND date(start_date, '+0 days') IS NOT NULL
          AND date(start_date, '+0 days') = start_date
        ),
        end_date TEXT NOT NULL CHECK (
          length(end_date) = 10
          AND end_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
          AND date(end_date, '+0 days') IS NOT NULL
          AND date(end_date, '+0 days') = end_date
          AND end_date >= start_date
        ),
        generation_type TEXT NOT NULL CHECK (
          generation_type IN ('automatic', 'manual')
        ),
        allocation_strategy TEXT NOT NULL CHECK (
          allocation_strategy IN ('priority_based', 'balanced')
        ),
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        CHECK (
          (plan_type = 'weekly' AND parent_plan_id IS NULL)
          OR plan_type = 'daily'
        ),
        CHECK (
          (plan_type = 'daily' AND start_date = end_date)
          OR (
            plan_type = 'weekly'
            AND date(start_date, '+6 days') IS NOT NULL
            AND end_date = date(start_date, '+6 days')
          )
        ),
        FOREIGN KEY (semester_id)
          REFERENCES semesters(id) ON DELETE RESTRICT,
        FOREIGN KEY (parent_plan_id, semester_id)
          REFERENCES study_plans(id, semester_id) ON DELETE RESTRICT
      )
    ''');
    await database.execute('''
      CREATE UNIQUE INDEX idx_study_plans_id_semester
      ON study_plans(id, semester_id)
    ''');
    await database.execute('''
      CREATE INDEX idx_study_plans_semester_id
      ON study_plans(semester_id)
    ''');
    await database.execute('''
      CREATE INDEX idx_study_plans_plan_type
      ON study_plans(plan_type)
    ''');
    await database.execute('''
      CREATE INDEX idx_study_plans_parent_plan_id
      ON study_plans(parent_plan_id)
    ''');
    await database.execute('''
      CREATE INDEX idx_study_plans_date_range
      ON study_plans(start_date, end_date)
    ''');

    // Validate that a daily plan's parent is weekly in the application layer.
    await database.execute('''
      CREATE TABLE study_plan_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        plan_id INTEGER NOT NULL,
        semester_id INTEGER NOT NULL,
        item_type TEXT NOT NULL CHECK (item_type IN ('study', 'break')),
        study_task_id INTEGER,
        subject_id INTEGER,
        title TEXT NOT NULL CHECK (length(title) > 0),
        item_date TEXT NOT NULL CHECK (
          length(item_date) = 10
          AND item_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
          AND date(item_date, '+0 days') IS NOT NULL
          AND date(item_date, '+0 days') = item_date
        ),
        start_time TEXT NOT NULL CHECK (
          length(start_time) = 5
          AND start_time GLOB '[0-2][0-9]:[0-5][0-9]'
          AND substr(start_time, 1, 2) BETWEEN '00' AND '23'
        ),
        end_time TEXT NOT NULL CHECK (
          length(end_time) = 5
          AND end_time GLOB '[0-2][0-9]:[0-5][0-9]'
          AND substr(end_time, 1, 2) BETWEEN '00' AND '23'
          AND end_time > start_time
        ),
        planned_minutes INTEGER NOT NULL CHECK (planned_minutes > 0),
        item_status TEXT NOT NULL CHECK (
          item_status IN ('pending', 'completed', 'skipped')
        ),
        is_customized INTEGER NOT NULL DEFAULT 0 CHECK (is_customized IN (0, 1)),
        sort_order INTEGER NOT NULL DEFAULT 0 CHECK (sort_order >= 0),
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        CHECK (
          (item_type = 'study' AND study_task_id IS NOT NULL AND subject_id IS NOT NULL)
          OR (item_type = 'break' AND study_task_id IS NULL AND subject_id IS NULL)
        ),
        FOREIGN KEY (plan_id, semester_id)
          REFERENCES study_plans(id, semester_id) ON DELETE RESTRICT,
        FOREIGN KEY (study_task_id, subject_id, semester_id)
          REFERENCES study_tasks(id, subject_id, semester_id) ON DELETE RESTRICT
      )
    ''');
    await database.execute('''
      CREATE INDEX idx_study_plan_items_plan_semester
      ON study_plan_items(plan_id, semester_id)
    ''');
    await database.execute('''
      CREATE INDEX idx_study_plan_items_semester_id
      ON study_plan_items(semester_id)
    ''');
    await database.execute('''
      CREATE INDEX idx_study_plan_items_task_subject_semester
      ON study_plan_items(study_task_id, subject_id, semester_id)
    ''');
    await database.execute('''
      CREATE INDEX idx_study_plan_items_subject_id
      ON study_plan_items(subject_id)
    ''');
    await database.execute('''
      CREATE INDEX idx_study_plan_items_item_date
      ON study_plan_items(item_date)
    ''');
    await database.execute('''
      CREATE INDEX idx_study_plan_items_item_status
      ON study_plan_items(item_status)
    ''');
    await database.execute('''
      CREATE INDEX idx_study_plan_items_is_customized
      ON study_plan_items(is_customized)
    ''');
  }
}
