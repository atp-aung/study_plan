import 'package:sqflite/sqflite.dart';

import '../models/subject_model.dart';

class SubjectLocalDataSource {
  const SubjectLocalDataSource(this._database);

  final Database _database;

  Future<List<SubjectModel>> getSubjectsBySemester(int semesterId) async {
    final rows = await _database.query(
      'subjects',
      where: 'semester_id = ?',
      whereArgs: [semesterId],
      orderBy: 'id ASC',
    );
    return rows.map(SubjectModel.fromMap).toList();
  }

  Future<SubjectModel?> getSubjectById(int id) async {
    final rows = await _database.query(
      'subjects',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : SubjectModel.fromMap(rows.first);
  }

  Future<List<SubjectModel>> getActiveSubjectsBySemester(int semesterId) async {
    final rows = await _database.query(
      'subjects',
      where: 'semester_id = ? AND deleted_at IS NULL',
      whereArgs: [semesterId],
      orderBy: 'id ASC',
    );
    return rows.map(SubjectModel.fromMap).toList();
  }

  Future<int> insertSubject(SubjectModel subject) {
    final values = subject.toMap()..remove('id');
    return _database.insert('subjects', values);
  }

  Future<int> updateSubject(SubjectModel subject) {
    final id = subject.id;
    if (id == null) {
      throw ArgumentError('Cannot update a subject without an id.');
    }

    final values = subject.toMap()..remove('id');
    return _database.update(
      'subjects',
      values,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> softDeleteSubject(int id) {
    final deletedAt = DateTime.now().toUtc().toIso8601String();
    return _database.update(
      'subjects',
      {'deleted_at': deletedAt, 'updated_at': deletedAt},
      where: 'id = ? AND deleted_at IS NULL',
      whereArgs: [id],
    );
  }
}
