import '../../../core/database/app_database.dart';
import '../domain/bep_unit_member.dart';

/// Öğrenci bazlı BEP geliştirme birimi kayıtları.
class BepUnitMemberDao {
  const BepUnitMemberDao(this._database);

  final AppDatabase _database;

  Future<List<BepUnitMember>> fetchForStudent(int studentId) async {
    final rows = await _database.db.query(
      'bep_unit_members',
      where: 'student_id = ?',
      whereArgs: [studentId],
      orderBy: 'sort_order ASC, rowid ASC',
    );
    return rows.map(BepUnitMember.fromMap).toList();
  }

  Future<void> replaceForStudent(
    int studentId,
    List<BepUnitMember> members,
  ) async {
    await _database.db.transaction((txn) async {
      await txn.delete(
        'bep_unit_members',
        where: 'student_id = ?',
        whereArgs: [studentId],
      );
      final batch = txn.batch();
      for (final member in members) {
        batch.insert('bep_unit_members', member.toMap());
      }
      await batch.commit(noResult: true);
    });
  }
}
