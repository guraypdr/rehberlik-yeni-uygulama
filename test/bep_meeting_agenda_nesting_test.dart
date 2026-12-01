import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rehberlik_app/core/providers/session_provider.dart';
import 'package:rehberlik_app/features/special_education/domain/bep_meeting.dart';
import 'package:rehberlik_app/features/special_education/domain/bep_unit_member.dart';
import 'package:rehberlik_app/features/special_education/domain/student_subject_need.dart';
import 'package:rehberlik_app/features/special_education/presentation/bep_unit_members_provider.dart';
import 'package:rehberlik_app/features/special_education/presentation/student_subject_needs_provider.dart';
import 'package:rehberlik_app/features/special_education/presentation/widgets/bep_meeting_agenda_view.dart';
import 'package:rehberlik_app/features/special_education/presentation/widgets/bep_meeting_dialog.dart';
import 'package:rehberlik_app/features/special_education/presentation/special_education_student_profile_page.dart';
import 'package:rehberlik_app/features/students/domain/student.dart';
import 'package:rehberlik_app/features/students/presentation/students_provider.dart';
import 'package:rehberlik_app/features/teachers/domain/teacher.dart';

class _StudentsNotifier extends StudentsNotifier {
  _StudentsNotifier(this.students);

  final List<Student> students;
  Student? updated;

  @override
  Future<List<Student>> build() async => students;

  @override
  Future<void> updateStudent(Student student) async {
    updated = student;
    state = AsyncValue.data([student]);
  }
}

class _UnitMembersNotifier extends BepUnitMembersNotifier {
  _UnitMembersNotifier(this.members);

  final List<BepUnitMember> members;

  @override
  Future<List<BepUnitMember>> build(int studentId) async => members;
}

class _NeedsNotifier extends StudentSubjectNeedsNotifier {
  _NeedsNotifier(this.items);

  final List<StudentSubjectNeed> items;

  @override
  Future<List<StudentSubjectNeed>> build(int studentId) async => items;
}

BepMeeting _meeting() => BepMeeting(
  id: 1,
  studentId: 1,
  studentName: 'Ayşe Kaya',
  studentNumber: '101',
  className: '9/A',
  studentBirthDate: '2010-01-02',
  studentGender: 'Kız',
  meetingDate: '2026-11-11',
  agendaItems: bepMeetingAgendaItems,
  decisions: [for (final item in bepMeetingAgendaItems) '$item kararı'],
  teacherIds: const [5],
  teacherNames: const ['Zeynep Arı'],
  createdAt: '2026-11-11',
);

const _needs = [
  StudentSubjectNeed(
    studentId: 1,
    classSubjectId: 1,
    subjectName: 'Matematik',
    weeklyHours: 4,
    requiresSupportEducation: true,
    requiresBep: false,
    isExempt: false,
    teacherName: 'Zeynep Arı',
  ),
];

void main() {
  test('parseBepMeasures satır ve virgül ayrımlarını temizler', () {
    expect(parseBepMeasures('Ön sırada oturtulması\nSınavlarda ek süre'), [
      'Ön sırada oturtulması',
      'Sınavlarda ek süre',
    ]);
    expect(parseBepMeasures('• Ön sırada\n- Ek süre'), [
      'Ön sırada',
      'Ek süre',
    ]);
    expect(parseBepMeasures('  '), isEmpty);
    expect(parseBepMeasures(null), isEmpty);
  });

  testWidgets('tedbirler ve ders tabloları ilgili gündemlerin altındadır', (
    tester,
  ) async {
    final measuresIndex = bepMeetingAgendaItems.indexOf(bepMeasuresAgendaItem);
    final needsIndex = bepMeetingAgendaItems.indexOf(bepSubjectNeedsAgendaItem);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(null),
          studentSubjectNeedsProvider.overrideWith(
            () => _NeedsNotifier(_needs),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: BepMeetingAgendaView(
                meeting: _meeting(),
                measures: 'Ön sırada oturtulması\nSınavlarda ek süre',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tedbirler yalnızca tedbir gündem maddesinin altında görünür.
    expect(
      find.descendant(
        of: find.byKey(Key('bep_agenda_block_$measuresIndex')),
        matching: find.byKey(Key('bep_agenda_measures_$measuresIndex')),
      ),
      findsOneWidget,
    );
    expect(find.text('• Ön sırada oturtulması'), findsOneWidget);
    expect(find.byKey(const Key('bep_agenda_measures_0')), findsNothing);

    // Ders tabloları yalnızca destek eğitim gündem maddesinin altındadır.
    expect(
      find.descendant(
        of: find.byKey(Key('bep_agenda_block_$needsIndex')),
        matching: find.byKey(Key('bep_agenda_subject_needs_$needsIndex')),
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('bep_agenda_subject_decision_0')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('bep_agenda_subject_needs_0')), findsNothing);

    // Gündem sayısı sabit; otomatik içerikler yeni madde eklemez.
    expect(find.byKey(const Key('bep_agenda_block_8')), findsNothing);
  });

  testWidgets('toplantı ekleme sihirbazında içerikler ilgili kartlardadır', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const student = Student(
      id: 1,
      classId: 2,
      number: '101',
      name: 'Ayşe',
      surname: 'Kaya',
      createdAt: '2026-11-11',
      hasSpecialEducation: true,
      className: '9/A',
      schoolAndClassroomMeasures: 'Ön sırada oturtulması',
    );
    const teachers = [
      Teacher(id: 5, name: 'Zeynep', surname: 'Arı', branch: 'Türkçe'),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(null),
          studentSubjectNeedsProvider.overrideWith(
            () => _NeedsNotifier(_needs),
          ),
          bepUnitMembersProvider.overrideWith(
            () => _UnitMembersNotifier(const [
              BepUnitMember(
                studentId: 1,
                key: 'teacher_5',
                type: BepUnitMemberType.teacher,
                refId: 5,
                name: 'Zeynep Arı',
                roleLabel: 'Ders Öğretmeni',
              ),
            ]),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: BepMeetingDialog(
              students: const [student],
              teachers: teachers,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('bep_meeting_continue')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('bep_meeting_continue')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('bep_meeting_continue')));
    await tester.pumpAndSettle();

    final measuresIndex = bepMeetingAgendaItems.indexOf(bepMeasuresAgendaItem);
    final needsIndex = bepMeetingAgendaItems.indexOf(bepSubjectNeedsAgendaItem);
    expect(find.byKey(const Key('bep_meeting_step_decisions')), findsOneWidget);
    expect(
      find.byKey(Key('bep_decision_field_$measuresIndex')),
      findsOneWidget,
    );
    expect(find.text('• Ön sırada oturtulması'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(Key('bep_agenda_subject_needs_$needsIndex')),
      150,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('bep_meeting_step_decisions')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(Key('bep_agenda_subject_needs_$needsIndex')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('bep_agenda_subject_decision_0')),
      findsOneWidget,
    );
  });

  test(
    'hazır cümle diğer tedbirleri temizler ve giriş cümlesi güncellendi',
    () {
      expect(bepMeetingDecisionHints.first, endsWith('toplantı başlamıştır.'));
      expect(
        hasNoExtraMeasures('Ön sırada oturtulması\n$bepNoExtraMeasuresText'),
        isTrue,
      );
      expect(
        sanitizeBepMeasures('Ön sırada oturtulması\n$bepNoExtraMeasuresText'),
        bepNoExtraMeasuresText,
      );
      expect(
        sanitizeBepMeasures('  Ön sırada oturtulması  '),
        'Ön sırada oturtulması',
      );
    },
  );

  testWidgets('ek tedbir gerekmiyor seçilirse başka tedbir eklenemez', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const student = Student(
      id: 1,
      classId: 2,
      number: '101',
      name: 'Ayşe',
      surname: 'Kaya',
      createdAt: '2026-11-11',
      hasSpecialEducation: true,
      className: '9/A',
      schoolAndClassroomMeasures: 'Ön sırada oturtulması',
    );
    final studentsNotifier = _StudentsNotifier([student]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(null),
          studentsProvider.overrideWith(() => studentsNotifier),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: SpecialEducationStudentProfilePage(student: student),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final editButton = find.byKey(const Key('edit_student_measures'));
    await tester.ensureVisible(editButton);
    await tester.tap(editButton);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('measures_text_field')), findsOneWidget);
    await tester.tap(find.byKey(const Key('no_extra_measures_checkbox')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('measures_text_field')), findsNothing);
    expect(find.text(bepNoExtraMeasuresText), findsWidgets);

    await tester.tap(find.byKey(const Key('save_student_measures')));
    await tester.pumpAndSettle();
    expect(
      studentsNotifier.updated?.schoolAndClassroomMeasures,
      bepNoExtraMeasuresText,
    );
  });

  testWidgets('hazır cümle tutanakta tek başına gösterilir', (tester) async {
    final measuresIndex = bepMeetingAgendaItems.indexOf(bepMeasuresAgendaItem);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(null)],
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: BepMeetingAgendaView(
                meeting: _meeting(),
                measures: 'Ön sırada oturtulması\n$bepNoExtraMeasuresText',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byKey(Key('bep_agenda_block_$measuresIndex')),
        matching: find.byKey(Key('bep_agenda_measures_$measuresIndex')),
      ),
      findsOneWidget,
    );
    expect(find.text(bepNoExtraMeasuresText), findsOneWidget);
    expect(find.text(bepMeasuresIntroText), findsNothing);
    expect(find.text('• Ön sırada oturtulması'), findsNothing);
  });

  test('aile bilgilendirme plani ve sonraki toplanti modeli', () {
    const plan = BepFamilyNotificationPlan(
      frequency: BepNotificationFrequency.quarterly,
      method: BepNotificationMethod.online,
    );
    expect(plan.frequency.label, '3 Aylık');
    expect(plan.method.label, 'Çevrimiçi Toplantı');
    expect(plan.toJson(), {'frequency': 'quarterly', 'method': 'online'});
    final restored = BepFamilyNotificationPlan.fromJson(plan.toJson());
    expect(restored.frequency, BepNotificationFrequency.quarterly);
    expect(restored.method, BepNotificationMethod.online);
  });

  testWidgets(
    'sonraki toplanti ve aile bilgilendirme alanlari gundem altinda',
    (tester) async {
      final nextIndex = bepMeetingAgendaItems.indexOf(bepNextMeetingAgendaItem);
      final familyIndex = bepMeetingAgendaItems.indexOf(
        bepFamilyNotificationAgendaItem,
      );
      final meeting = BepMeeting(
        id: 1,
        studentId: 1,
        studentName: 'Ayse Kaya',
        studentBirthDate: '2010-01-02',
        studentNumber: '101',
        className: '9/A',
        studentGender: 'Kiz',
        meetingDate: '2026-11-11',
        agendaItems: bepMeetingAgendaItems,
        decisions: const [],
        teacherIds: const [5],
        teacherNames: const ['Zeynep Ari'],
        createdAt: '2026-11-11',
        nextMeetingDate: '2026-12-15',
        familyNotificationPlans: const [
          BepFamilyNotificationPlan(
            frequency: BepNotificationFrequency.monthly,
            method: BepNotificationMethod.phone,
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(null)],
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: BepMeetingAgendaView(meeting: meeting, measures: ''),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('bep_agenda_next_meeting_date')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('bep_agenda_family_notification')),
        findsOneWidget,
      );
      expect(nextIndex, isNonNegative);
      expect(familyIndex, isNonNegative);
    },
  );
}
