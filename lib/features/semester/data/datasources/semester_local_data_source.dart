import 'package:sqflite/sqflite.dart';

import '../models/semester_model.dart';

class SemesterLocalDataSource {
  const SemesterLocalDataSource(this._database);

  final Database _database;

  Future<List<SemesterModel>> getAllSemesters() async {
    final rows = await _database.query('semesters', orderBy: 'id ASC');
    return rows.map(SemesterModel.fromMap).toList();
  }

  Future<SemesterModel?> getSemesterById(int id) async {
    final rows = await _database.query(
      'semesters',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : SemesterModel.fromMap(rows.first);
  }

  Future<SemesterModel?> getActiveSemester() async {
    final rows = await _database.query(
      'semesters',
      where: 'status = ?',
      whereArgs: ['active'],
      limit: 1,
    );
    return rows.isEmpty ? null : SemesterModel.fromMap(rows.first);
  }

  Future<int> insertSemester(SemesterModel semester) {
    final values = semester.toMap()..remove('id');
    return _database.insert('semesters', values);
  }

  Future<int> updateSemester(SemesterModel semester) {
    final id = semester.id;
    if (id == null) {
      throw ArgumentError('Cannot update a semester without an id.');
    }

    final values = semester.toMap()..remove('id');
    return _database.update(
      'semesters',
      values,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteSemester(int id) {
    return _database.delete('semesters', where: 'id = ?', whereArgs: [id]);
  }
}
