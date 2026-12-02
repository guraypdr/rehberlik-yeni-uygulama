import 'dart:convert';

import '../../../core/database/app_database.dart';
import '../domain/bep_meeting.dart';

class BepMeetingDao {
  const BepMeetingDao(this._database);

  final AppDatabase _database;

  Future<List<BepMeeting>> fetchAll() async {
    final rows = await _database.db.rawQuery('''
      SELECT
        m.id,
        m.student_id,
        s.name || ' ' || s.surname AS student_name,
        s.number AS student_number,
        g.label || ' / ' || c.branch AS class_name,
        sif.birth_date AS student_birth_date,
        s.gender AS student_gender,
        m.meeting_date,
        m.agenda_items,
        m.decisions,
        m.parent_attendees,
        m.staff_attendees,
        m.absent_unit_members,
        m.next_meeting_date,
        m.family_notification_plans,
        m.academic_performance,
        m.conversations,
        m.created_at,
        COALESCE(
          GROUP_CONCAT(t.name || ' ' || t.surname, '|||'),
          ''
        ) AS teacher_names,
        COALESCE(GROUP_CONCAT(mt.teacher_id, ','), '') AS teacher_ids
      FROM bep_meetings m
      JOIN students s ON s.id = m.student_id
      LEFT JOIN student_info_forms sif ON sif.student_id = s.id
      JOIN classes c ON c.id = s.class_id
      JOIN grade_levels g ON g.id = c.grade_level_id
      LEFT JOIN bep_meeting_teachers mt ON mt.meeting_id = m.id
      LEFT JOIN teachers t ON t.id = mt.teacher_id
      GROUP BY m.id
      ORDER BY m.meeting_date DESC, m.id DESC
    ''');
    return rows.map(_fromRow).toList();
  }

  Future<void> insert({
    required int studentId,
    required List<int> teacherIds,
    required String meetingDate,
    required List<String> agendaItems,
    required List<String> decisions,
    List<String> parentAttendees = const [],
    List<String> staffAttendees = const [],
    List<String> absentUnitMembers = const [],
    String? nextMeetingDate,
    List<BepFamilyNotificationPlan> familyNotificationPlans = const [],
    Map<String, BepPerformanceAnswer> academicPerformance = const {},
    List<String> conversations = const [],
  }) async {
    if (teacherIds.isEmpty) {
      throw ArgumentError('En az bir öğretmen toplantıya katılmalıdır.');
    }
    if (agendaItems.isEmpty) {
      throw ArgumentError('En az bir gündem maddesi seçilmelidir.');
    }

    await _database.db.transaction((txn) async {
      final meetingId = await txn.insert('bep_meetings', {
        'student_id': studentId,
        'meeting_date': meetingDate,
        'agenda_items': jsonEncode(agendaItems),
        'decisions': jsonEncode(decisions),
        'parent_attendees': jsonEncode(parentAttendees),
        'staff_attendees': jsonEncode(staffAttendees),
        'absent_unit_members': jsonEncode(absentUnitMembers),
        'next_meeting_date': nextMeetingDate,
        'family_notification_plans': jsonEncode(
          familyNotificationPlans.map((p) => p.toJson()).toList(),
        ),
        'academic_performance': jsonEncode(
          _encodePerformance(academicPerformance),
        ),
        'created_at': DateTime.now().toIso8601String(),
      });
      final batch = txn.batch();
      for (final teacherId in teacherIds.toSet()) {
        batch.insert('bep_meeting_teachers', {
          'meeting_id': meetingId,
          'teacher_id': teacherId,
        });
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> update({
    required int meetingId,
    required int studentId,
    required List<int> teacherIds,
    required String meetingDate,
    required List<String> agendaItems,
    required List<String> decisions,
    List<String> parentAttendees = const [],
    List<String> staffAttendees = const [],
    List<String> absentUnitMembers = const [],
    String? nextMeetingDate,
    List<BepFamilyNotificationPlan> familyNotificationPlans = const [],
    Map<String, BepPerformanceAnswer> academicPerformance = const {},
    List<String> conversations = const [],
  }) async {
    if (teacherIds.isEmpty) {
      throw ArgumentError('En az bir öğretmen toplantıya katılmalıdır.');
    }
    if (agendaItems.isEmpty) {
      throw ArgumentError('En az bir gündem maddesi seçilmelidir.');
    }

    await _database.db.transaction((txn) async {
      final updatedCount = await txn.update(
        'bep_meetings',
        {
          'student_id': studentId,
          'meeting_date': meetingDate,
          'agenda_items': jsonEncode(agendaItems),
          'decisions': jsonEncode(decisions),
          'parent_attendees': jsonEncode(parentAttendees),
          'staff_attendees': jsonEncode(staffAttendees),
          'absent_unit_members': jsonEncode(absentUnitMembers),
          'next_meeting_date': nextMeetingDate,
          'family_notification_plans': jsonEncode(
            familyNotificationPlans.map((p) => p.toJson()).toList(),
          ),
          'academic_performance': jsonEncode(
            _encodePerformance(academicPerformance),
          ),
        },
        where: 'id = ?',
        whereArgs: [meetingId],
      );
      if (updatedCount == 0) {
        throw StateError('Düzenlenecek BEP toplantısı bulunamadı.');
      }

      await txn.delete(
        'bep_meeting_teachers',
        where: 'meeting_id = ?',
        whereArgs: [meetingId],
      );
      final batch = txn.batch();
      for (final teacherId in teacherIds.toSet()) {
        batch.insert('bep_meeting_teachers', {
          'meeting_id': meetingId,
          'teacher_id': teacherId,
        });
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> delete(int meetingId) async {
    await _database.db.delete(
      'bep_meetings',
      where: 'id = ?',
      whereArgs: [meetingId],
    );
  }

  BepMeeting _fromRow(Map<String, Object?> row) {
    final agendaItems = jsonDecode(row['agenda_items']! as String) as List;
    final decisions = jsonDecode(row['decisions']! as String) as List;
    final parentAttendees =
        jsonDecode(row['parent_attendees'] as String? ?? '[]') as List;
    final staffAttendees =
        jsonDecode(row['staff_attendees'] as String? ?? '[]') as List;
    final absentUnitMembers =
        jsonDecode(row['absent_unit_members'] as String? ?? '[]') as List;
    final teacherNames = (row['teacher_names']! as String)
        .split('|||')
        .where((name) => name.isNotEmpty)
        .toList();
    final teacherIds = (row['teacher_ids']! as String)
        .split(',')
        .where((id) => id.isNotEmpty)
        .map(int.parse)
        .toList();
    return BepMeeting(
      id: row['id']! as int,
      studentId: row['student_id']! as int,
      studentName: row['student_name']! as String,
      studentNumber: row['student_number']! as String,
      className: row['class_name']! as String,
      studentBirthDate: row['student_birth_date'] as String?,
      studentGender: row['student_gender']! as String,
      meetingDate: row['meeting_date']! as String,
      agendaItems: agendaItems.cast<String>(),
      decisions: decisions.cast<String>(),
      teacherIds: teacherIds,
      teacherNames: teacherNames,
      parentAttendees: parentAttendees.cast<String>(),
      staffAttendees: staffAttendees.cast<String>(),
      absentUnitMembers: absentUnitMembers.cast<String>(),
      nextMeetingDate: _parseNullableText(row['next_meeting_date']),
      familyNotificationPlans: _parsePlans(row['family_notification_plans']),
      academicPerformance: _parsePerformance(row['academic_performance']),
      conversations: _parseStringList(row['conversations']),
      createdAt: row['created_at']! as String,
    );
  }

  static String? _parseNullableText(Object? value) {
    final text = (value as String?)?.trim();
    return (text == null || text.isEmpty) ? null : text;
  }

  static Map<String, Object?> _encodePerformance(
    Map<String, BepPerformanceAnswer> value,
  ) => {for (final e in value.entries) e.key: e.value.storageKey};

  static List<String> _parseStringList(Object? value) {
    if (value == null) return const [];
    final raw = (value as String).trim();
    if (raw.isEmpty) return const [];
    try {
      return (jsonDecode(raw) as List).cast<String>();
    } on FormatException {
      return const [];
    }
  }

  static Map<String, BepPerformanceAnswer> _parsePerformance(Object? value) {
    if (value == null) return const {};
    final raw = (value as String).trim();
    if (raw.isEmpty) return const {};
    try {
      final map = jsonDecode(raw) as Map;
      return map.map(
        (k, v) => MapEntry(
          k as String,
          BepPerformanceAnswer.fromStorage(v as String),
        ),
      );
    } on FormatException {
      return const {};
    }
  }

  static List<BepFamilyNotificationPlan> _parsePlans(Object? value) {
    if (value == null) return const [];
    final raw = (value as String).trim();
    if (raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .whereType<Map>()
          .map(
            (item) => BepFamilyNotificationPlan.fromJson(
              item.cast<String, Object?>(),
            ),
          )
          .toList();
    } on FormatException {
      return const [];
    }
  }
}
