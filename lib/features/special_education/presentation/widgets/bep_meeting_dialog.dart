import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rehberlik_app/core/validation/capitalize_first_input_formatter.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../students/domain/student.dart';
import '../../../teachers/domain/teacher.dart';
import '../../data/bep_meeting_pdf.dart';
import '../../domain/bep_meeting.dart';
import '../../domain/bep_unit_member.dart';
import '../../domain/student_subject_need.dart';
import '../bep_meetings_provider.dart';
import '../bep_unit_members_provider.dart';
import '../student_subject_needs_provider.dart';
import 'bep_subject_decisions_section.dart';

/// BEP toplantısı ekleme/düzenleme sihirbazı.
///
/// Adımlar: 1) Tarih ve toplantı no, 2) Veli katılımı, 3) Öğretmenler,
/// 4) Gündem maddeleri, 5) Alınan kararlar.
class BepMeetingDialog extends ConsumerStatefulWidget {
  const BepMeetingDialog({
    super.key,
    required this.students,
    required this.teachers,
    this.initialMeeting,
    this.initialStudentId,
  });

  final List<Student> students;
  final List<Teacher> teachers;
  final BepMeeting? initialMeeting;
  final int? initialStudentId;

  static Future<void> show(
    BuildContext context, {
    required List<Student> students,
    required List<Teacher> teachers,
    BepMeeting? initialMeeting,
    int? initialStudentId,
  }) => showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => BepMeetingDialog(
      students: students,
      teachers: teachers,
      initialMeeting: initialMeeting,
      initialStudentId: initialStudentId,
    ),
  );

  @override
  ConsumerState<BepMeetingDialog> createState() => _BepMeetingDialogState();
}

class _BepMeetingDialogState extends ConsumerState<BepMeetingDialog> {
  static const List<String> _stepTitles = [
    'Tarih ve Toplantı No',
    'Katılımcılar',
    'Gündem Maddeleri',
    'Gündem Görüşmeleri ve Kararlar',
  ];

  int? _studentId;
  DateTime _meetingDate = DateTime.now();
  final Set<String> _selectedParents = {};
  final Set<String> _selectedStaff = {};
  final Set<int> _teacherIds = {};
  List<BepUnitMember> _unitMembers = const [];
  final Set<String> _absentUnitKeys = {};
  final Map<String, String> _absentReasons = {};
  bool _unitSynced = false;
  final List<String> _agendaItems = [...bepMeetingAgendaItems];
  final Set<String> _selectedAgendaItems = {...bepMeetingAgendaItems};

  /// Seçilen her gündem maddesi için karar/not alanı.
  /// Key: gündem maddesi metni, Value: o madde için TextEditingController.
  final Map<String, TextEditingController> _decisionControllers = {};

  /// Gerçekleştirilen görüşme alanı (gündem başına, boş metin).
  final Map<String, TextEditingController> _conversationControllers = {};

  /// Birincil karara ek olarak, ayrı ayrı eklenen kararlar (gündem başına).
  final Map<String, List<TextEditingController>> _extraDecisionControllers = {};
  final TextEditingController _agendaController = TextEditingController();
  DateTime? _nextMeetingDate;
  final List<BepFamilyNotificationPlan> _familyPlans = [];
  final Map<String, BepPerformanceAnswer> _performanceAnswers = {};
  int _step = 0;
  bool _saving = false;

  bool get _isEditing => widget.initialMeeting != null;

  Student? get _selectedStudent =>
      widget.students.where((student) => student.id == _studentId).firstOrNull;

  /// Birim üyelerini varsayılan katılımcı olarak ekler; kayıtlı katılmama
  /// durumları varsa geri yükler.
  void _applyUnitMembers(List<BepUnitMember> members) {
    _unitSynced = true;
    _unitMembers = members;
    final meeting = widget.initialMeeting;
    for (final member in members) {
      final saved = meeting?.absentUnitMembers.firstWhere(
        (entry) => entry.startsWith('${member.name} ('),
        orElse: () => '',
      );
      final savedAbsence = saved ?? '';
      if (savedAbsence.isNotEmpty) {
        _absentUnitKeys.add(member.key);
        _absentReasons[member.key] =
            RegExp(r'\(([^)]+)\)$').firstMatch(savedAbsence)?.group(1) ??
            'Raporlu';
      } else {
        _addUnitMemberToParticipants(member);
      }
    }
  }

  void _addUnitMemberToParticipants(BepUnitMember member) {
    switch (member.type) {
      case BepUnitMemberType.parent:
        _selectedParents.add(member.name);
      case BepUnitMemberType.president:
      case BepUnitMemberType.counselor:
        _selectedStaff.add(member.name);
      case BepUnitMemberType.homeroom:
      case BepUnitMemberType.teacher:
        if (member.refId != null) _teacherIds.add(member.refId!);
    }
  }

  void _toggleUnitAttendance(BepUnitMember member, bool? attending) {
    setState(() {
      if (attending == true) {
        _absentUnitKeys.remove(member.key);
        _absentReasons.remove(member.key);
        _addUnitMemberToParticipants(member);
      } else {
        _absentUnitKeys.add(member.key);
        _absentReasons.putIfAbsent(member.key, () => 'Raporlu');
        switch (member.type) {
          case BepUnitMemberType.parent:
            _selectedParents.remove(member.name);
          case BepUnitMemberType.president:
          case BepUnitMemberType.counselor:
            _selectedStaff.remove(member.name);
          case BepUnitMemberType.homeroom:
          case BepUnitMemberType.teacher:
            if (member.refId != null) _teacherIds.remove(member.refId!);
        }
      }
    });
  }

  @override
  void initState() {
    super.initState();
    // Varsayılan gündem maddeleri için controller'ları öneri metinleriyle
    // başlat. Düzenlemede kaydedilmiş kararlar bunların üzerine yazılır.
    for (var i = 0; i < bepMeetingAgendaItems.length; i++) {
      final item = bepMeetingAgendaItems[i];
      final isRollCall = item == bepRollCallAgendaItem;
      final hint = !isRollCall && i < bepMeetingDecisionHints.length
          ? bepMeetingDecisionHints[i]
          : '';
      _decisionControllers[item] = TextEditingController(text: hint);
      if (isRollCall) {
        _conversationControllers[item] = TextEditingController(
          text: bepRollCallConversation,
        );
      }
    }

    final meeting = widget.initialMeeting;
    if (meeting != null) {
      _studentId = meeting.studentId;
      _teacherIds.addAll(meeting.teacherIds);
      _selectedParents.addAll(meeting.parentAttendees);
      _selectedStaff.addAll(meeting.staffAttendees);
      _agendaItems.addAll(
        meeting.agendaItems.where((item) => !_agendaItems.contains(item)),
      );
      _selectedAgendaItems
        ..clear()
        ..addAll(meeting.agendaItems);
      // Kaydedilmiş kararları: decisions[i] → agendaItems[i]'nin kararı.
      for (var i = 0; i < meeting.agendaItems.length; i++) {
        final agendaItem = meeting.agendaItems[i];
        final decision = i < meeting.decisions.length
            ? meeting.decisions[i]
            : '';
        final controller = _decisionControllers.putIfAbsent(
          agendaItem,
          () => TextEditingController(),
        );
        controller.text = decision;
      }
      _meetingDate = DateTime.tryParse(meeting.meetingDate) ?? DateTime.now();
      _nextMeetingDate = DateTime.tryParse(meeting.nextMeetingDate ?? '');
      _familyPlans.addAll(meeting.familyNotificationPlans);
      _performanceAnswers.addAll(meeting.academicPerformance);
    } else {
      _studentId = widget.initialStudentId ?? widget.students.firstOrNull?.id;
    }

    final studentId = _studentId;
    if (studentId != null) {
      final members = ref.read(bepUnitMembersProvider(studentId)).valueOrNull;
      if (members != null && members.isNotEmpty) _applyUnitMembers(members);
    }
  }

  @override
  void dispose() {
    _agendaController.dispose();
    for (final ctrl in _decisionControllers.values) {
      ctrl.dispose();
    }
    for (final ctrl in _conversationControllers.values) {
      ctrl.dispose();
    }
    for (final list in _extraDecisionControllers.values) {
      for (final ctrl in list) {
        ctrl.dispose();
      }
    }
    super.dispose();
  }

  /// Öğrencinin mevcut toplantılarına göre otomatik toplantı numarası.
  int get _meetingNumber {
    final studentId = _studentId;
    if (studentId == null) return 1;
    final meetings =
        ref.watch(bepMeetingsProvider).valueOrNull ?? const <BepMeeting>[];
    final editingId = widget.initialMeeting?.id;
    final date = _formatIso(_meetingDate);
    final before = meetings.where((meeting) {
      if (meeting.studentId != studentId || meeting.id == editingId) {
        return false;
      }
      final comparison = meeting.meetingDate.compareTo(date);
      if (comparison != 0) return comparison < 0;
      return editingId == null || meeting.id < editingId;
    }).length;
    return before + 1;
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final studentId = _studentId;
    ref.listen(bepUnitMembersProvider(studentId ?? 0), (_, next) {
      final members = next.valueOrNull;
      if (!_unitSynced && studentId != null && members != null) {
        _applyUnitMembers(members);
      }
    });
    final studentSubjects = studentId == null
        ? const <StudentSubjectNeed>[]
        : ref.watch(studentSubjectNeedsProvider(studentId)).valueOrNull ??
              const <StudentSubjectNeed>[];

    return AlertDialog(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _isEditing ? 'BEP Toplantısını Düzenle' : 'BEP Toplantısı Oluştur',
          ),
          const SizedBox(height: 2),
          Text(
            'Adım ${_step + 1}/${_stepTitles.length} · ${_stepTitles[_step]}',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
      content: SizedBox(
        width: (screenSize.width - 64).clamp(280.0, 680.0).toDouble(),
        height: (screenSize.height * 0.62).clamp(260.0, 620.0).toDouble(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: LinearProgressIndicator(
                value: (_step + 1) / _stepTitles.length,
                minHeight: 5,
                backgroundColor: AppColors.surfaceMuted,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Expanded(child: _stepBody(studentSubjects)),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('İptal'),
        ),
        if (_step > 0)
          TextButton(
            key: const Key('bep_meeting_back'),
            onPressed: _saving ? null : () => setState(() => _step -= 1),
            child: const Text('Geri'),
          ),
        FilledButton.icon(
          key: Key(
            _step == _stepTitles.length - 1
                ? 'bep_meeting_save'
                : 'bep_meeting_continue',
          ),
          onPressed: _saving || !_canContinue
              ? null
              : _step == _stepTitles.length - 1
              ? _save
              : () => setState(() => _step += 1),
          icon: _saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(
                  _step == _stepTitles.length - 1
                      ? Icons.save_outlined
                      : Icons.arrow_forward,
                ),
          label: Text(
            _step == _stepTitles.length - 1
                ? (_isEditing ? 'Değişiklikleri Kaydet' : 'Toplantıyı Kaydet')
                : 'İleri',
          ),
        ),
      ],
    );
  }

  bool get _canContinue => switch (_step) {
    2 => _selectedAgendaItems.isNotEmpty,
    3 => _teacherIds.isNotEmpty,
    _ => true,
  };

  Widget _stepBody(List<StudentSubjectNeed> studentSubjects) => switch (_step) {
    0 => _dateStep(),
    1 => _guardianStep(),
    2 => _agendaStep(),
    _ => _decisionStep(studentSubjects),
  };

  Widget _studentBanner() {
    final student = _selectedStudent;
    if (student == null) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          const Icon(Icons.person_outline, size: 18),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              '${student.fullName} · ${student.number} · '
              '${student.displayClass}',
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
        ],
      ),
    );
  }

  Widget _dateStep() => ListView(
    key: const Key('bep_meeting_step_date'),
    children: [
      _studentBanner(),
      const SizedBox(height: AppSpacing.lg),
      OutlinedButton.icon(
        key: const Key('bep_meeting_date'),
        onPressed: _pickDate,
        icon: const Icon(Icons.calendar_today_outlined),
        label: Text('Toplantı tarihi: ${_formatDate(_meetingDate)}'),
      ),
      const SizedBox(height: AppSpacing.lg),
      Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          children: [
            Icon(Icons.tag, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Toplantı No',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  Text(
                    '$_meetingNumber',
                    key: const Key('bep_meeting_number'),
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ],
              ),
            ),
            Text(
              'Otomatik',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.sm),
      Text(
        'Toplantı numarası öğrencinin önceki toplantılarına göre otomatik '
        'hesaplanır.',
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
      ),
    ],
  );

  Widget _guardianStep() {
    return ListView(
      key: const Key('bep_meeting_step_guardians'),
      children: [
        Text(
          'Toplantıya katılanlar BEP geliştirme biriminden otomatik gelir. '
          'Katılmayanları işaretleyip nedenini seçin.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.sm),
        if (_unitMembers.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              'Bu öğrenci için BEP geliştirme birimi tanımlanmadı.',
              key: Key('bep_meeting_no_unit_members'),
            ),
          )
        else
          for (final member in _unitMembers) ...[
            CheckboxListTile(
              key: Key('bep_unit_attendance_${member.key}'),
              contentPadding: EdgeInsets.zero,
              value: !_absentUnitKeys.contains(member.key),
              title: Text('${member.name} · ${member.roleLabel}'),
              onChanged: (selected) => _toggleUnitAttendance(member, selected),
            ),
            if (_absentUnitKeys.contains(member.key))
              Padding(
                padding: const EdgeInsets.only(
                  left: AppSpacing.lg,
                  bottom: AppSpacing.xs,
                ),
                child: DropdownButtonFormField<String>(
                  key: Key('bep_unit_absence_reason_${member.key}'),
                  initialValue: _absentReasons[member.key] ?? 'Raporlu',
                  decoration: const InputDecoration(
                    labelText: 'Katılmama nedeni',
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Raporlu', child: Text('Raporlu')),
                    DropdownMenuItem(value: 'İzinli', child: Text('İzinli')),
                  ],
                  onChanged: (value) => setState(
                    () => _absentReasons[member.key] = value ?? 'Raporlu',
                  ),
                ),
              ),
          ],
      ],
    );
  }

  Widget _agendaStep() => ListView(
    key: const Key('bep_meeting_step_agenda'),
    children: [
      Text(
        'Görüşülecek gündem maddelerini seçin.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      for (var index = 0; index < _agendaItems.length; index++)
        CheckboxListTile(
          key: Key('bep_meeting_agenda_$index'),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _selectedAgendaItems.contains(_agendaItems[index]),
          title: Text('${index + 1}. ${_agendaItems[index]}'),
          onChanged: (selected) => setState(() {
            if (selected == true) {
              _selectedAgendaItems.add(_agendaItems[index]);
            } else {
              _selectedAgendaItems.remove(_agendaItems[index]);
            }
          }),
        ),
      _itemInput(
        key: const Key('bep_meeting_agenda_input'),
        controller: _agendaController,
        hintText: 'Yeni gündem maddesi',
        onAdd: _addAgendaItem,
      ),
    ],
  );

  Widget _decisionStep(List<StudentSubjectNeed> studentSubjects) {
    // Sadece seçili gündem maddelerini göster (sırayla).
    final selectedOrdered = [
      for (final item in _agendaItems)
        if (_selectedAgendaItems.contains(item)) item,
    ];

    return ListView(
      key: const Key('bep_meeting_step_decisions'),
      children: [
        Text(
          'Her gündem maddesi için görüşme sonucu veya alınan kararı yazın.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.sm),
        for (var i = 0; i < selectedOrdered.length; i++) ...[
          _agendaDecisionCard(
            index: i,
            agendaItem: selectedOrdered[i],
            studentSubjects: studentSubjects,
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }

  Widget _agendaDecisionCard({
    required int index,
    required String agendaItem,
    required List<StudentSubjectNeed> studentSubjects,
  }) {
    final ctrl = _decisionControllers.putIfAbsent(
      agendaItem,
      () => TextEditingController(),
    );
    final studentMeasures = _selectedStudent?.schoolAndClassroomMeasures;
    final noExtraMeasures = hasNoExtraMeasures(studentMeasures);
    final measureItems = noExtraMeasures
        ? const <String>[]
        : parseBepMeasures(studentMeasures);
    final hintIndex = bepMeetingAgendaItems.indexOf(agendaItem);
    final hintText =
        hintIndex >= 0 && hintIndex < bepMeetingDecisionHints.length
        ? bepMeetingDecisionHints[hintIndex]
        : 'Bu gündem maddesi için alınan kararı yazın...';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border.all(color: Theme.of(context).dividerColor),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${index + 1}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  agendaItem,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          // Gerçekleştirilen görüşme (boş metin alanı).
          TextField(
            inputFormatters: [CapitalizeFirstInputFormatter()],
            key: Key('bep_conversation_field_$index'),
            controller: _conversationControllers.putIfAbsent(
              agendaItem,
              () => TextEditingController(
                text: agendaItem == bepRollCallAgendaItem
                    ? bepRollCallConversation
                    : '',
              ),
            ),
            maxLines: 3,
            decoration: InputDecoration(
              labelText: 'Gerçekleştirilen görüşme',
              hintText: 'Bu gündem kapsamında yapılan görüşmeleri yazın',
              hintStyle: TextStyle(
                color: Theme.of(context).hintColor.withValues(alpha: 0.7),
                fontSize: 12,
              ),
              isDense: true,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          // Alınan karar(lar): birincil karar + ayrıca eklenenler.
          Text('Alınan karar', style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: AppSpacing.xs),
          TextField(
            inputFormatters: [CapitalizeFirstInputFormatter()],
            key: Key('bep_decision_field_$index'),
            controller: ctrl,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: TextStyle(
                color: Theme.of(context).hintColor.withValues(alpha: 0.7),
                fontSize: 12,
              ),
              isDense: true,
            ),
          ),
          ...[
            for (final (i, extra)
                in (_extraDecisionControllers[agendaItem] ??
                        const <TextEditingController>[])
                    .indexed) ...[
              const SizedBox(height: AppSpacing.xs),
              Row(
                key: Key('bep_extra_decision_${index}_$i'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      inputFormatters: [CapitalizeFirstInputFormatter()],
                      controller: extra,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        hintText: 'Ayrı karar',
                        isDense: true,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline, size: 18),
                    onPressed: () => _removeExtraDecision(agendaItem, i),
                  ),
                ],
              ),
            ],
          ],
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: Key('bep_add_decision_$index'),
              onPressed: () => _addExtraDecision(agendaItem),
              icon: const Icon(Icons.add),
              label: const Text('Karar ekle'),
            ),
          ),
          if (agendaItem == bepMeasuresAgendaItem &&
              (noExtraMeasures || measureItems.isNotEmpty))
            Padding(
              key: Key('bep_agenda_measures_$index'),
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: noExtraMeasures
                  ? Text(
                      bepNoExtraMeasuresText,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          bepMeasuresIntroText,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        for (final measure in measureItems)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: Text(
                              '• $measure',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                      ],
                    ),
            ),
          if (agendaItem == bepRollCallAgendaItem)
            ...(() {
              final absent = [
                for (final member in _unitMembers)
                  if (_absentUnitKeys.contains(member.key))
                    '${member.name} (${_absentReasons[member.key] ?? 'Raporlu'})',
              ];
              final text = buildBepAbsenceExplanation(absent);
              if (text.isEmpty) return const <Widget>[SizedBox.shrink()];
              return <Widget>[
                Padding(
                  key: const Key('bep_agenda_absence'),
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Text(
                    text,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ];
            })(),
          if (agendaItem == bepSubjectNeedsAgendaItem &&
              studentSubjects.isNotEmpty)
            Padding(
              key: Key('bep_agenda_subject_needs_$index'),
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: BepSubjectDecisionsSection(
                needs: studentSubjects,
                embedded: true,
              ),
            ),
          if (agendaItem == bepNextMeetingAgendaItem)
            _nextMeetingDateField(index),
          if (agendaItem == bepFamilyNotificationAgendaItem)
            _familyNotificationTable(index),
          if (agendaItem == bepAcademicPerformanceAgendaItem)
            _academicPerformanceTable(index),
        ],
      ),
    );
  }

  /// Bir sonraki BEP toplantısı tarihini seçen alan.
  Widget _nextMeetingDateField(int index) {
    final value = _nextMeetingDate;
    return Padding(
      key: Key('bep_next_meeting_date_field_$index'),
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: InkWell(
        onTap: () async {
          final selected = await showDatePicker(
            context: context,
            initialDate: value ?? DateTime.now().add(const Duration(days: 30)),
            firstDate: DateTime(2000),
            lastDate: DateTime(2100),
            helpText: 'Bir sonraki BEP toplantısı tarihi',
          );
          if (selected != null) setState(() => _nextMeetingDate = selected);
        },
        child: InputDecorator(
          decoration: const InputDecoration(
            labelText: 'Bir sonraki toplantı tarihi',
            border: OutlineInputBorder(),
            suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
          ),
          child: Text(
            value == null ? 'Tarih seçin' : _formatDate(value),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ),
    );
  }

  /// Aile bilgilendirme sürecinin sıklık/yöntem dinamik tablosu.
  Widget _familyNotificationTable(int index) {
    return Padding(
      key: Key('bep_family_notification_table_$index'),
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Aile bilgilendirme planı',
            style: Theme.of(context).textTheme.labelMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Table(
            border: TableBorder.all(color: Theme.of(context).dividerColor),
            columnWidths: const {
              0: FlexColumnWidth(2),
              1: FlexColumnWidth(2),
              2: IntrinsicColumnWidth(),
            },
            children: [
              const TableRow(
                decoration: BoxDecoration(color: Color(0xFFF1F5F9)),
                children: [
                  Padding(
                    padding: EdgeInsets.all(8),
                    child: Text('Bilgilendirme sıklığı'),
                  ),
                  Padding(
                    padding: EdgeInsets.all(8),
                    child: Text('Bilgilendirme yöntemi'),
                  ),
                  SizedBox(),
                ],
              ),
              for (var row = 0; row < _familyPlans.length; row++)
                TableRow(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(4),
                      child: DropdownButtonFormField<BepNotificationFrequency>(
                        key: Key('bep_family_freq_$row'),
                        initialValue: _familyPlans[row].frequency,
                        decoration: const InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                        ),
                        items: [
                          for (final item in BepNotificationFrequency.values)
                            DropdownMenuItem(
                              value: item,
                              child: Text(item.label),
                            ),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() {
                            _familyPlans[row] = BepFamilyNotificationPlan(
                              frequency: value,
                              method: _familyPlans[row].method,
                            );
                          });
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(4),
                      child: DropdownButtonFormField<BepNotificationMethod>(
                        key: Key('bep_family_method_$row'),
                        initialValue: _familyPlans[row].method,
                        decoration: const InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                        ),
                        items: [
                          for (final item in BepNotificationMethod.values)
                            DropdownMenuItem(
                              value: item,
                              child: Text(item.label),
                            ),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() {
                            _familyPlans[row] = BepFamilyNotificationPlan(
                              frequency: _familyPlans[row].frequency,
                              method: value,
                            );
                          });
                        },
                      ),
                    ),
                    IconButton(
                      key: Key('bep_family_remove_$row'),
                      icon: const Icon(Icons.remove_circle_outline, size: 18),
                      onPressed: () =>
                          setState(() => _familyPlans.removeAt(row)),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const Key('bep_family_add_row'),
              onPressed: () => setState(
                () => _familyPlans.add(
                  const BepFamilyNotificationPlan(
                    frequency: BepNotificationFrequency.monthly,
                    method: BepNotificationMethod.faceToFace,
                  ),
                ),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Satır ekle'),
            ),
          ),
        ],
      ),
    );
  }

  /// Eğitsel performans değerlendirme tablosu (Evet / Hayır / Gözlemlenmedi).
  Widget _academicPerformanceTable(int index) {
    final textTheme = Theme.of(context).textTheme;
    // Bölüm gruplarını koruyarak listele.
    final sections = <String, List<BepPerformanceCriterion>>{};
    for (final item in bepAcademicPerformanceCriteria) {
      sections.putIfAbsent(item.section, () => []).add(item);
    }

    Widget cell(String text, {bool header = false}) => Padding(
      padding: const EdgeInsets.all(6),
      child: Text(
        text,
        style: textTheme.bodySmall?.copyWith(
          fontWeight: header ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
    );

    return Padding(
      key: Key('bep_academic_performance_table_$index'),
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Table(
        border: TableBorder.all(color: Theme.of(context).dividerColor),
        columnWidths: const {
          0: FlexColumnWidth(2.4),
          1: FlexColumnWidth(3),
          2: FlexColumnWidth(1.4),
        },
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          for (final section in sections.entries) ...[
            TableRow(
              decoration: const BoxDecoration(color: Color(0xFFE2E8F0)),
              children: [cell(section.key, header: true), cell(''), cell('')],
            ),
            for (final criterion in section.value)
              TableRow(
                children: [
                  cell(criterion.criterion),
                  cell(criterion.example),
                  Padding(
                    padding: const EdgeInsets.all(4),
                    child: DropdownButton<BepPerformanceAnswer>(
                      key: Key('bep_perf_${criterion.key}'),
                      isExpanded: true,
                      value:
                          _performanceAnswers[criterion.key] ??
                          BepPerformanceAnswer.gorulenmedi,
                      underline: const SizedBox.shrink(),
                      items: [
                        for (final answer in BepPerformanceAnswer.values)
                          DropdownMenuItem(
                            value: answer,
                            child: Text(
                              answer.label,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() {
                          _performanceAnswers[criterion.key] = value;
                        });
                      },
                    ),
                  ),
                ],
              ),
          ],
        ],
      ),
    );
  }

  Widget _itemInput({
    required Key key,
    required TextEditingController controller,
    required String hintText,
    required VoidCallback onAdd,
  }) => Row(
    children: [
      Expanded(
        child: TextField(
          inputFormatters: [CapitalizeFirstInputFormatter()],
          key: key,
          controller: controller,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => onAdd(),
          decoration: InputDecoration(hintText: hintText),
        ),
      ),
      IconButton(
        onPressed: onAdd,
        tooltip: 'Ekle',
        icon: const Icon(Icons.add_circle_outline),
      ),
    ],
  );

  void _addExtraDecision(String agendaItem) {
    setState(() {
      _extraDecisionControllers
          .putIfAbsent(agendaItem, () => [])
          .add(TextEditingController());
    });
  }

  void _removeExtraDecision(String agendaItem, int index) {
    setState(() {
      final list = _extraDecisionControllers[agendaItem];
      if (list != null && index < list.length) {
        list.removeAt(index).dispose();
      }
    });
  }

  void _addAgendaItem() {
    final item = _agendaController.text.trim();
    if (item.isEmpty || _agendaItems.contains(item)) return;
    setState(() {
      _agendaItems.add(item);
      _selectedAgendaItems.add(item);
      _decisionControllers.putIfAbsent(item, () => TextEditingController());
      _agendaController.clear();
    });
  }

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _meetingDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (selected != null) setState(() => _meetingDate = selected);
  }

  Future<void> _save() async {
    final student = _selectedStudent;
    if (student == null) return;

    setState(() => _saving = true);
    try {
      final notifier = ref.read(bepMeetingsProvider.notifier);
      final teacherIds = _teacherIds.toList();
      final agendaItems = [
        for (final item in _agendaItems)
          if (_selectedAgendaItems.contains(item)) item,
      ];
      // Her gündem maddesinin kararını aynı sırayla kaydet.
      String karar(String item) {
        final primary = _decisionControllers[item]?.text.trim() ?? '';
        final extras =
            (_extraDecisionControllers[item] ?? const <TextEditingController>[])
                .map((c) => c.text.trim())
                .where((t) => t.isNotEmpty);
        return [primary, ...extras].where((t) => t.isNotEmpty).join('\n');
      }

      final decisions = [for (final item in agendaItems) karar(item)];
      // Gerçekleştirilen görüşmeleri aynı sırayla kaydet.
      final conversations = [
        for (final item in agendaItems)
          _conversationControllers[item]?.text.trim() ?? '',
      ];
      final parentAttendees = _selectedParents.toList();
      final staffAttendees = _selectedStaff.toList();
      final absentUnitMembers = [
        for (final member in _unitMembers)
          if (_absentUnitKeys.contains(member.key))
            '${member.name} (${_absentReasons[member.key] ?? 'Raporlu'})',
      ];
      final meeting = widget.initialMeeting;
      if (meeting == null) {
        await notifier.addMeeting(
          studentId: student.id,
          teacherIds: teacherIds,
          meetingDate: _formatIso(_meetingDate),
          agendaItems: agendaItems,
          decisions: decisions,
          parentAttendees: parentAttendees,
          staffAttendees: staffAttendees,
          absentUnitMembers: absentUnitMembers,
          nextMeetingDate: _nextMeetingDate == null
              ? null
              : _formatIso(_nextMeetingDate!),
          familyNotificationPlans: List.of(_familyPlans),
          academicPerformance: Map.of(_performanceAnswers),
          conversations: conversations,
        );
      } else {
        await notifier.updateMeeting(
          meetingId: meeting.id,
          studentId: student.id,
          teacherIds: teacherIds,
          meetingDate: _formatIso(_meetingDate),
          agendaItems: agendaItems,
          decisions: decisions,
          parentAttendees: parentAttendees,
          staffAttendees: staffAttendees,
          absentUnitMembers: absentUnitMembers,
          nextMeetingDate: _nextMeetingDate == null
              ? null
              : _formatIso(_nextMeetingDate!),
          familyNotificationPlans: List.of(_familyPlans),
          academicPerformance: Map.of(_performanceAnswers),
          conversations: conversations,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('BEP toplantısı kaydedilemedi: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  static String _formatIso(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  static String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.'
      '${date.month.toString().padLeft(2, '0')}.${date.year}';
}
