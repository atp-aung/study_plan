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
      statements.where(
        (statement) => statement.contains('CREATE UNIQUE INDEX'),
      ),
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

  test('version 3 creates study tasks with constraints and indexes', () async {
    final database = _RecordingDatabaseExecutor();

    await DatabaseMigrations.onCreate(database, 3);

    final statements = database.statements;
    expect(statements, hasLength(14));
    expect(
      statements[7],
      contains('CREATE UNIQUE INDEX idx_subjects_id_semester_id'),
    );
    expect(statements[7], contains('ON subjects(id, semester_id)'));

    final createTasks = statements[8];
    expect(createTasks, contains('CREATE TABLE study_tasks'));
    expect(
      createTasks,
      contains('title TEXT NOT NULL CHECK (length(title) > 0)'),
    );
    expect(
      createTasks,
      contains(
        'description TEXT CHECK (description IS NULL OR length(description) <= 500)',
      ),
    );
    expect(
      createTasks,
      contains(
        "priority TEXT NOT NULL CHECK (priority IN ('high', 'medium', 'low'))",
      ),
    );
    expect(createTasks, contains('CHECK (estimated_minutes > 0)'));
    expect(
      createTasks,
      contains("status IN ('pending', 'in_progress', 'completed')"),
    );
    expect(createTasks, contains('FOREIGN KEY (subject_id, semester_id)'));
    expect(
      createTasks,
      contains('REFERENCES subjects(id, semester_id) ON DELETE RESTRICT'),
    );
    expect(createTasks, contains("date(due_date, '+0 days') IS NOT NULL"));
    expect(createTasks, contains("date(due_date, '+0 days') = due_date"));

    expect(statements[9], contains('ON study_tasks(semester_id)'));
    expect(statements[10], contains('ON study_tasks(subject_id, semester_id)'));
    expect(statements[11], contains('ON study_tasks(status)'));
    expect(statements[12], contains('ON study_tasks(due_date)'));
    expect(statements[13], contains('ON study_tasks(deleted_at)'));
  });

  test('version 2 databases upgrade by applying version 3 migration', () async {
    final database = _RecordingDatabaseExecutor();

    await DatabaseMigrations.onUpgrade(database, 2, 3);

    expect(database.statements, hasLength(7));
    expect(
      database.statements[0],
      contains('CREATE UNIQUE INDEX idx_subjects_id_semester_id'),
    );
    expect(database.statements[1], contains('CREATE TABLE study_tasks'));
  });

  test('version 4 creates timer sessions with constraints and indexes', () async {
    final database = _RecordingDatabaseExecutor();

    await DatabaseMigrations.onCreate(database, 4);

    final statements = database.statements;
    expect(statements, hasLength(21));
    expect(
      statements[14],
      contains('CREATE UNIQUE INDEX idx_study_tasks_id_subject_semester'),
    );
    expect(
      statements[14],
      contains('ON study_tasks(id, subject_id, semester_id)'),
    );

    final createTimerSessions = statements[15];
    expect(createTimerSessions, contains('CREATE TABLE timer_sessions'));
    expect(createTimerSessions, contains('study_task_id INTEGER NOT NULL'));
    expect(
      createTimerSessions,
      contains("timer_type IN ('stopwatch', 'pomodoro')"),
    );
    expect(
      createTimerSessions,
      contains("session_status IN ('completed', 'interrupted', 'cancelled')"),
    );
    expect(
      createTimerSessions,
      contains(
        'actual_study_seconds INTEGER NOT NULL CHECK (actual_study_seconds >= 0)',
      ),
    );
    expect(
      createTimerSessions,
      contains(
        'actual_break_seconds INTEGER NOT NULL CHECK (actual_break_seconds >= 0)',
      ),
    );
    expect(createTimerSessions, contains('ended_at TEXT'));
    expect(
      createTimerSessions,
      contains('FOREIGN KEY (study_task_id, subject_id, semester_id)'),
    );
    expect(
      createTimerSessions,
      contains(
        'REFERENCES study_tasks(id, subject_id, semester_id) ON DELETE RESTRICT',
      ),
    );

    expect(
      statements[16],
      contains('ON timer_sessions(study_task_id, subject_id, semester_id)'),
    );
    expect(statements[17], contains('ON timer_sessions(subject_id)'));
    expect(statements[18], contains('ON timer_sessions(semester_id)'));
    expect(statements[19], contains('ON timer_sessions(started_at)'));
    expect(statements[20], contains('ON timer_sessions(session_status)'));
  });

  test('version 3 databases upgrade by applying version 4 migration', () async {
    final database = _RecordingDatabaseExecutor();

    await DatabaseMigrations.onUpgrade(database, 3, 4);

    expect(database.statements, hasLength(7));
    expect(
      database.statements[0],
      contains('CREATE UNIQUE INDEX idx_study_tasks_id_subject_semester'),
    );
    expect(database.statements[1], contains('CREATE TABLE timer_sessions'));
  });

  test('version 5 creates class schedules and exceptions', () async {
    final database = _RecordingDatabaseExecutor();

    await DatabaseMigrations.onCreate(database, 5);

    final statements = database.statements;
    expect(statements, hasLength(34));
    expect(
      statements[21],
      contains('ALTER TABLE semesters ADD COLUMN academic_year'),
    );
    expect(statements[22], contains('ADD COLUMN start_date TEXT CHECK'));
    expect(statements[23], contains('ADD COLUMN end_date TEXT CHECK'));
    expect(
      statements
          .skip(21)
          .take(13)
          .where((statement) => statement.contains('CREATE TABLE semesters')),
      isEmpty,
    );

    final createSchedules = statements[24];
    expect(createSchedules, contains('CREATE TABLE class_schedules'));
    expect(createSchedules, contains('day_of_week BETWEEN 1 AND 7'));
    expect(createSchedules, contains('end_time > start_time'));
    expect(createSchedules, contains('effective_until >= effective_from'));
    expect(createSchedules, contains('FOREIGN KEY (subject_id, semester_id)'));
    expect(
      createSchedules,
      contains('REFERENCES subjects(id, semester_id) ON DELETE RESTRICT'),
    );
    expect(statements[29], contains('ON class_schedules(id, semester_id)'));

    final createExceptions = statements[30];
    expect(
      createExceptions,
      contains('CREATE TABLE class_schedule_exceptions'),
    );
    expect(
      createExceptions,
      contains(
        "exception_type IN ('cancelled', 'modified', 'replacement', 'extra')",
      ),
    );
    expect(
      createExceptions,
      contains('FOREIGN KEY (original_schedule_id, semester_id)'),
    );
    expect(
      createExceptions,
      contains(
        'REFERENCES class_schedules(id, semester_id) ON DELETE RESTRICT',
      ),
    );
    expect(createExceptions, contains('FOREIGN KEY (subject_id, semester_id)'));
    expect(createExceptions, contains('start_time IS NOT NULL'));
    expect(createExceptions, contains('original_schedule_id IS NULL'));
    expect(createExceptions, contains('end_time > start_time'));

    expect(statements[25], contains('ON class_schedules(semester_id)'));
    expect(
      statements[26],
      contains('ON class_schedules(subject_id, semester_id)'),
    );
    expect(statements[27], contains('ON class_schedules(day_of_week)'));
    expect(
      statements[28],
      contains('ON class_schedules(effective_from, effective_until)'),
    );
    expect(
      statements[31],
      contains('ON class_schedule_exceptions(semester_id, exception_date)'),
    );
    expect(
      statements[32],
      contains(
        'ON class_schedule_exceptions(original_schedule_id, semester_id)',
      ),
    );
    expect(
      statements[33],
      contains('ON class_schedule_exceptions(subject_id, semester_id)'),
    );
  });

  test('version 4 databases upgrade by applying version 5 migration', () async {
    final database = _RecordingDatabaseExecutor();

    await DatabaseMigrations.onUpgrade(database, 4, 5);

    expect(database.statements, hasLength(13));
    expect(
      database.statements.first,
      contains('ALTER TABLE semesters ADD COLUMN academic_year'),
    );
    expect(database.statements[3], contains('CREATE TABLE class_schedules'));
    expect(
      database.statements[9],
      contains('CREATE TABLE class_schedule_exceptions'),
    );
  });

  test('version 6 requires a subject for modified exceptions', () async {
    final database = _RecordingDatabaseExecutor();

    await DatabaseMigrations.onUpgrade(database, 5, 6);

    expect(database.statements, hasLength(7));
    final createTable = database.statements[0];
    final modifiedRuleStart = createTable.indexOf(
      "exception_type = 'modified'",
    );
    final replacementRuleStart = createTable.indexOf(
      "exception_type = 'replacement'",
    );
    final modifiedRule = createTable.substring(
      modifiedRuleStart,
      replacementRuleStart,
    );
    expect(modifiedRule, contains('original_schedule_id IS NOT NULL'));
    expect(modifiedRule, contains('original_date IS NOT NULL'));
    expect(modifiedRule, contains('subject_id IS NOT NULL'));
    expect(modifiedRule, contains('start_time IS NOT NULL'));
    expect(modifiedRule, contains('end_time IS NOT NULL'));

    expect(
      database.statements[1],
      contains('INSERT INTO class_schedule_exceptions_v6'),
    );
    expect(database.statements[1], contains('COALESCE'));
    expect(
      database.statements[2],
      contains('DROP TABLE class_schedule_exceptions'),
    );
    expect(
      database.statements[3],
      contains('RENAME TO class_schedule_exceptions'),
    );
    expect(
      database.statements[4],
      contains('ON class_schedule_exceptions(semester_id, exception_date)'),
    );
  });

  test('version 7 creates daily activities, weekdays, and exceptions', () async {
    final database = _RecordingDatabaseExecutor();

    await DatabaseMigrations.onCreate(database, 7);

    final statements = database.statements;
    expect(statements, hasLength(50));

    final createActivities = statements[41];
    expect(createActivities, contains('CREATE TABLE daily_activities'));
    expect(createActivities, contains('semester_id INTEGER'));
    expect(createActivities, contains('category IN ('));
    expect(createActivities, contains("'sleep', 'meal', 'commute'"));
    expect(createActivities, contains("'rest', 'personal', 'other'"));
    expect(
      createActivities,
      contains("recurrence_type IN ('daily', 'weekly')"),
    );
    expect(
      createActivities,
      contains('is_flexible INTEGER NOT NULL DEFAULT 0'),
    );
    expect(createActivities, contains('CHECK (end_time > start_time)'));
    expect(createActivities, contains('end_date >= start_date'));
    expect(
      createActivities,
      contains(
        'FOREIGN KEY (semester_id) REFERENCES semesters(id) ON DELETE RESTRICT',
      ),
    );

    final createWeekdays = statements[42];
    expect(createWeekdays, contains('CREATE TABLE daily_activity_weekdays'));
    expect(
      createWeekdays,
      contains('PRIMARY KEY (daily_activity_id, day_of_week)'),
    );
    expect(createWeekdays, contains('day_of_week BETWEEN 1 AND 7'));
    expect(
      createWeekdays,
      contains('REFERENCES daily_activities(id) ON DELETE CASCADE'),
    );

    final createExceptions = statements[43];
    expect(
      createExceptions,
      contains('CREATE TABLE daily_activity_exceptions'),
    );
    expect(
      createExceptions,
      contains("exception_type IN ('cancelled', 'modified', 'extra')"),
    );
    expect(createExceptions, contains('category IS NULL OR category IN'));
    expect(createExceptions, contains('title IS NOT NULL'));
    expect(createExceptions, contains('is_flexible IS NOT NULL'));
    expect(createExceptions, contains('end_time > start_time'));
    expect(
      createExceptions,
      contains('REFERENCES daily_activities(id) ON DELETE RESTRICT'),
    );

    expect(statements[44], contains('ON daily_activities(semester_id)'));
    expect(statements[45], contains('ON daily_activities(recurrence_type)'));
    expect(
      statements[46],
      contains('ON daily_activities(start_date, end_date)'),
    );
    expect(statements[47], contains('ON daily_activity_weekdays(day_of_week)'));
    expect(
      statements[48],
      contains(
        'ON daily_activity_exceptions(daily_activity_id, exception_date)',
      ),
    );
    expect(
      statements[49],
      contains('ON daily_activity_exceptions(exception_date)'),
    );
    expect(
      statements
          .skip(41)
          .where((statement) => statement.contains('CREATE TRIGGER')),
      isEmpty,
    );
  });

  test('version 6 databases upgrade by applying version 7 migration', () async {
    final database = _RecordingDatabaseExecutor();

    await DatabaseMigrations.onUpgrade(database, 6, 7);

    expect(database.statements, hasLength(9));
    expect(database.statements[0], contains('CREATE TABLE daily_activities'));
    expect(
      database.statements[1],
      contains('CREATE TABLE daily_activity_weekdays'),
    );
    expect(
      database.statements[2],
      contains('CREATE TABLE daily_activity_exceptions'),
    );
  });

  test('version 8 creates study plans and plan items', () async {
    final database = _RecordingDatabaseExecutor();

    await DatabaseMigrations.onCreate(database, 8);

    final statements = database.statements;
    expect(statements, hasLength(64));

    final createPlans = statements[50];
    expect(createPlans, contains('CREATE TABLE study_plans'));
    expect(createPlans, contains("plan_type IN ('weekly', 'daily')"));
    expect(createPlans, contains("generation_type IN ('automatic', 'manual')"));
    expect(
      createPlans,
      contains("allocation_strategy IN ('priority_based', 'balanced')"),
    );
    expect(
      createPlans,
      contains("plan_type = 'weekly' AND parent_plan_id IS NULL"),
    );
    expect(
      createPlans,
      contains("plan_type = 'daily' AND start_date = end_date"),
    );
    expect(createPlans, contains("date(start_date, '+6 days')"));
    expect(createPlans, contains('FOREIGN KEY (parent_plan_id, semester_id)'));
    expect(
      createPlans,
      contains('REFERENCES study_plans(id, semester_id) ON DELETE RESTRICT'),
    );

    final createItems = statements[56];
    expect(createItems, contains('CREATE TABLE study_plan_items'));
    expect(createItems, contains("item_type IN ('study', 'break')"));
    expect(
      createItems,
      contains("item_status IN ('pending', 'completed', 'skipped')"),
    );
    expect(createItems, contains('study_task_id IS NOT NULL'));
    expect(
      createItems,
      contains("item_type = 'break' AND study_task_id IS NULL"),
    );
    expect(createItems, contains('length(title) > 0'));
    expect(createItems, contains('planned_minutes > 0'));
    expect(createItems, contains('is_customized INTEGER NOT NULL DEFAULT 0'));
    expect(createItems, contains('sort_order INTEGER NOT NULL DEFAULT 0'));
    expect(createItems, contains('FOREIGN KEY (plan_id, semester_id)'));
    expect(
      createItems,
      contains('REFERENCES study_plans(id, semester_id) ON DELETE RESTRICT'),
    );
    expect(
      createItems,
      contains('FOREIGN KEY (study_task_id, subject_id, semester_id)'),
    );
    expect(
      createItems,
      contains(
        'REFERENCES study_tasks(id, subject_id, semester_id) ON DELETE RESTRICT',
      ),
    );
    expect(createItems, isNot(contains('item_status TEXT NOT NULL DEFAULT')));

    expect(statements[51], contains('ON study_plans(id, semester_id)'));
    expect(statements[52], contains('ON study_plans(semester_id)'));
    expect(statements[53], contains('ON study_plans(plan_type)'));
    expect(statements[54], contains('ON study_plans(parent_plan_id)'));
    expect(statements[55], contains('ON study_plans(start_date, end_date)'));
    expect(
      statements[57],
      contains('ON study_plan_items(plan_id, semester_id)'),
    );
    expect(statements[58], contains('ON study_plan_items(semester_id)'));
    expect(
      statements[59],
      contains('ON study_plan_items(study_task_id, subject_id, semester_id)'),
    );
    expect(statements[60], contains('ON study_plan_items(subject_id)'));
    expect(statements[61], contains('ON study_plan_items(item_date)'));
    expect(statements[62], contains('ON study_plan_items(item_status)'));
    expect(statements[63], contains('ON study_plan_items(is_customized)'));
  });

  test('version 7 databases upgrade by applying version 8 migration', () async {
    final database = _RecordingDatabaseExecutor();

    await DatabaseMigrations.onUpgrade(database, 7, 8);

    expect(database.statements, hasLength(14));
    expect(database.statements[0], contains('CREATE TABLE study_plans'));
    expect(database.statements[6], contains('CREATE TABLE study_plan_items'));
  });

  test('requires a migration for each future version', () async {
    final database = _RecordingDatabaseExecutor();

    await expectLater(
      DatabaseMigrations.onUpgrade(database, 8, 9),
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
