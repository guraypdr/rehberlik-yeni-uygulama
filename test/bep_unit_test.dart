import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:rehberlik_app/core/database/app_database.dart';
import 'package:rehberlik_app/core/providers/session_provider.dart';
import 'package:rehberlik_app/features/classes/presentation/classes_provider.dart';
import 'package:rehberlik_app/features/settings/domain/school_staff.dart';
import 'package:rehberlik_app/features/settings/presentation/school_staff_provider.dart';
import 'package:rehberlik_app/features/special_education/data/bep_meeting_pdf.dart';
import 'package:rehberlik_app/features/special_education/data/bep_unit_member_dao.dart';
import 'package:rehberlik_app/features/special_education/domain/bep_meeting.dart';
import 'package:rehberlik_app/features/special_education/domain/bep_unit_member.dart';
import 'package:rehberlik_app/features/special_education/presentation/bep_meetings_provider.dart';
import 'package:rehberlik_app/features/special_education/presentation/bep_unit_members_provider.dart';
import 'package:rehberlik_app/features/special_education/presentation/special_education_student_profile_page.dart';
import 'package:rehberlik_app/features/special_education/presentation/widgets/bep_meeting_dialog.dart';
import 'package:rehberlik_app/features/students/domain/student.dart';
import 'package:rehberlik_app/features/students/presentation/students_provider.dart';
import 'package:rehberlik_app/features/teachers/domain/teacher.dart';
import 'package:rehberlik_app/features/teachers/presentation/teachers_provider.dart';

class _FakeUnitNotifier extends BepUnitMembersNotifier {
  _FakeUnitNotifier(this.members);

  final List<BepUnitMember> members;
  List<BepUnitMember>? saved;

  @override
  Future<List<BepUnitMember>> build(int studentId) async => members;

  @override
  Future<void> save(List<BepUnitMember> next) async {
    saved = next;
    state = AsyncValue.data(next);
  }
}

class _StaffNotifier extends SchoolStaffNotifier {
  @override
  Future<List<SchoolStaff>> build() async => const [
    SchoolStaff(
      id: 7,
      role: SchoolStaffRole.principal,
      name: 'Ahmet',
      surname: 'Yılmaz',
    ),
    SchoolStaff(
      id: 8,
      role: SchoolStaffRole.counselor,
      name: 'Elif',
      surname: 'Şahin',
    ),
  ];
}

class _TeachersNotifier extends TeachersNotifier {
  @override
  Future<List<Teacher>> build() async => const [
    Teacher(id: 5, name: 'Zeynep', surname: 'Arı', branch: 'Türkçe'),
  ];
}

const _student = Student(
  id: 1,
  classId: 2,
  number: '101',
  name: 'Ayşe',
  surname: 'Kaya',
  createdAt: '2026-11-11',
  hasSpecialEducation: true,
  className: '9/A',
  motherName: 'Fatma',
  motherSurname: 'Kaya',
);

void main() {
  test('katılmayan üyeler için tutanak açıklaması üretilir', () {
    expect(buildBepAbsenceExplanation(const []), isEmpty);
    expect(
      buildBepAbsenceExplanation(const ['Fatma Kaya (Raporlu)']),
      'Fatma Kaya raporlu olduğu için toplantıya katılmamıştır. '
      'Diğer üyelerin toplantıda hazır bulunduğu görülmüştür.',
    );
  });

  test('birim üyeleri öğrenci bazında kaydedilir ve okunur', () async {
    final directory = await Directory.systemTemp.createTemp();
    final path = p.join(directory.path, 'bep_unit_test.db');
    final database = await AppDatabase.open(path);
    try {
      await database.db.execute('PRAGMA foreign_keys = OFF');
      final dao = BepUnitMemberDao(database);
      final member = BepUnitMember(
        studentId: 1,
        key: 'staff_7',
        type: BepUnitMemberType.president,
        refId: 7,
        name: 'Ahmet Yılmaz',
        roleLabel: BepUnitMemberType.president.roleLabel,
        sortOrder: 0,
      );
      await dao.replaceForStudent(1, [member]);

      final loaded = await dao.fetchForStudent(1);
      expect(loaded, hasLength(1));
      expect(loaded.first.type, BepUnitMemberType.president);
      expect(loaded.first.name, 'Ahmet Yılmaz');
    } finally {
      await database.close();
      await directory.delete(recursive: true);
    }
  });

  testWidgets('profilde birim üyeleri seçilip kaydedilebilir', (tester) async {
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final unitNotifier = _FakeUnitNotifier(const []);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(null),
          studentsProvider.overrideWith(
            () => _StudentsNotifier(const [_student]),
          ),
          schoolStaffProvider.overrideWith(_StaffNotifier.new),
          teachersProvider.overrideWith(_TeachersNotifier.new),
          classesProvider.overrideWith(_ClassesNotifier.new),
          bepUnitMembersProvider.overrideWith(() => unitNotifier),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: SpecialEducationStudentProfilePage(student: _student),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('bep_unit_president')), findsOneWidget);
    expect(find.byKey(const Key('bep_unit_counselor')), findsOneWidget);
    expect(find.byKey(const Key('save_bep_unit_members')), findsOneWidget);

    final save = find.byKey(const Key('save_bep_unit_members'));
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(unitNotifier.saved, isNotNull);
  });

  testWidgets('katılmayan birim üyesi nedeniyle tutanaka açıklama eklenir', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final parentMember = BepUnitMember(
      studentId: 1,
      key: 'parent_mother',
      type: BepUnitMemberType.parent,
      name: 'Fatma Kaya',
      roleLabel: BepUnitMemberType.parent.roleLabel,
    );
    final unitNotifier = _FakeUnitNotifier([parentMember]);
    final meetingsNotifier = _MeetingsNotifier();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(null),
          studentsProvider.overrideWith(
            () => _StudentsNotifier(const [_student]),
          ),
          teachersProvider.overrideWith(_TeachersNotifier.new),
          schoolStaffProvider.overrideWith(_StaffNotifier.new),
          bepUnitMembersProvider.overrideWith(() => unitNotifier),
          bepMeetingsProvider.overrideWith(() => meetingsNotifier),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: BepMeetingDialog(
              students: [_student],
              teachers: [
                Teacher(
                  id: 5,
                  name: 'Zeynep',
                  surname: 'Arı',
                  branch: 'Türkçe',
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('bep_meeting_continue')));
    await tester.pumpAndSettle();

    final attendance = find.byKey(
      const Key('bep_unit_attendance_parent_mother'),
    );
    expect(
      tester.widget<CheckboxListTile>(attendance).value,
      isTrue,
      reason: 'Varsayılan olarak tüm birim üyeleri katılmış sayılır.',
    );
    await tester.tap(attendance);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('bep_unit_absence_reason_parent_mother')),
      findsOneWidget,
    );
  });
}

class _StudentsNotifier extends StudentsNotifier {
  _StudentsNotifier(this.students);
  final List<Student> students;

  @override
  Future<List<Student>> build() async => students;
}

class _ClassesNotifier extends ClassesNotifier {
  @override
  Future<ClassesState> build() async => const ClassesState();
}

class _MeetingsNotifier extends BepMeetingsNotifier {
  @override
  Future<List<BepMeeting>> build() async => const [];
}
