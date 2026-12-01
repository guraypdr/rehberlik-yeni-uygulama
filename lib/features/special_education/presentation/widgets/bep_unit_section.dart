import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../classes/presentation/classes_provider.dart';
import '../../../settings/domain/school_staff.dart';
import '../../../settings/presentation/school_staff_provider.dart';
import '../../../students/domain/student.dart';
import '../../../teachers/domain/teacher.dart';
import '../../../teachers/presentation/teachers_provider.dart';
import '../../domain/bep_unit_member.dart';
import '../bep_unit_members_provider.dart';
import '../student_subject_needs_provider.dart';

/// Özel eğitim öğrencisi profilinde BEP geliştirme birimi tanımı.
///
/// Dersine giren öğretmenler ve sınıf rehber öğretmeni otomatik eklenir;
/// başkan, psikolojik danışman ve veli kullanıcı tarafından seçilir.
class BepUnitSection extends ConsumerStatefulWidget {
  const BepUnitSection({super.key, required this.student});

  final Student student;

  @override
  ConsumerState<BepUnitSection> createState() => _BepUnitSectionState();
}

class _BepUnitSectionState extends ConsumerState<BepUnitSection> {
  int? _presidentId;
  int? _counselorId;
  String? _parentKey;
  bool _initialized = false;
  bool _saving = false;

  void _loadSaved() {
    if (_initialized) return;
    _initialized = true;
    final saved =
        ref.read(bepUnitMembersProvider(widget.student.id)).valueOrNull ??
        const <BepUnitMember>[];
    for (final member in saved) {
      if (member.type == BepUnitMemberType.president) {
        _presidentId = member.refId;
      } else if (member.type == BepUnitMemberType.counselor) {
        _counselorId = member.refId;
      } else if (member.type == BepUnitMemberType.parent) {
        _parentKey = member.key;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    _loadSaved();

    final staff = ref.watch(schoolStaffProvider).valueOrNull ?? const [];
    final teachers = ref.watch(teachersProvider).valueOrNull ?? const [];
    final classes = ref.watch(classesProvider).valueOrNull?.classes ?? const [];
    final needs =
        ref.watch(studentSubjectNeedsProvider(widget.student.id)).valueOrNull ??
        const [];
    final textTheme = Theme.of(context).textTheme;

    final administrators = staff.where((s) => s.role.isAdministrator).toList();
    final counselors = staff
        .where((s) => s.role == SchoolStaffRole.counselor)
        .toList();

    final schoolClass = classes
        .where((item) => item.id == widget.student.classId)
        .firstOrNull;
    final homeroom = teachers
        .where((teacher) => teacher.id == schoolClass?.teacherId)
        .firstOrNull;

    final subjectNames = needs
        .map((need) => need.teacherName?.trim().toLowerCase() ?? '')
        .where((name) => name.isNotEmpty)
        .toSet();
    final subjectTeachers = teachers
        .where(
          (teacher) =>
              subjectNames.contains(teacher.fullName.trim().toLowerCase()),
        )
        .toList();

    final parents = <(String key, String label)>[
      if (widget.student.motherName?.trim().isNotEmpty ?? false)
        (
          'parent_mother',
          '${widget.student.motherName} ${widget.student.motherSurname ?? ''}'
              .trim(),
        ),
      if (widget.student.fatherName?.trim().isNotEmpty ?? false)
        (
          'parent_father',
          '${widget.student.fatherName} ${widget.student.fatherSurname ?? ''}'
              .trim(),
        ),
    ];

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('BEP Geliştirme Birimi', style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<int>(
            key: const Key('bep_unit_president'),
            initialValue: _presidentId,
            decoration: const InputDecoration(
              labelText: 'BEP Geliştirme Birimi Başkanı',
            ),
            items: [
              const DropdownMenuItem<int>(value: null, child: Text('Seçiniz')),
              for (final member in administrators)
                DropdownMenuItem<int>(
                  value: member.id,
                  child: Text('${member.fullName} (${member.role.label})'),
                ),
            ],
            onChanged: (value) => setState(() => _presidentId = value),
          ),
          const SizedBox(height: AppSpacing.sm),
          DropdownButtonFormField<int>(
            key: const Key('bep_unit_counselor'),
            initialValue: _counselorId,
            decoration: const InputDecoration(labelText: 'Psikolojik Danışman'),
            items: [
              const DropdownMenuItem<int>(value: null, child: Text('Seçiniz')),
              for (final member in counselors)
                DropdownMenuItem<int>(
                  value: member.id,
                  child: Text(member.fullName),
                ),
            ],
            onChanged: (value) => setState(() => _counselorId = value),
          ),
          // Sınıf rehber öğretmeni bilgisi: seçilmeye kapalı, yalnızca bilgi.
          if (homeroom != null)
            Padding(
              key: const Key('bep_unit_class_teacher_info'),
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Row(
                children: [
                  const Icon(Icons.school_outlined, size: 18),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Sınıf Rehber Öğretmeni: ${homeroom.fullName}',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          DropdownButtonFormField<String>(
            key: const Key('bep_unit_parent'),
            initialValue: _parentKey,
            decoration: const InputDecoration(labelText: 'Öğrenci Velisi'),
            items: [
              const DropdownMenuItem<String>(
                value: null,
                child: Text('Seçiniz'),
              ),
              for (final parent in parents)
                DropdownMenuItem<String>(
                  value: parent.$1,
                  child: Text(parent.$2),
                ),
            ],
            onChanged: (value) => setState(() => _parentKey = value),
          ),
          if (parents.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(
                'Öğrencinin anne/baba bilgisi bulunmuyor.',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          Text('Otomatik Eklenen Üyeler', style: textTheme.labelMedium),
          const SizedBox(height: AppSpacing.xs),
          // Öğrencinin dersine giren öğretmenler otomatik birim üyesidir;
          // sınıf rehber öğretmeni zaten eklenmiş olanı tekrarlamaz.
          for (final teacher in subjectTeachers.where(
            (item) => homeroom == null || item.id != homeroom.id,
          ))
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.person_outline, size: 18),
              title: Text('${teacher.fullName} · Ders Öğretmeni'),
            ),
          if (subjectTeachers.isEmpty)
            Text(
              'Ders öğretmeni bilgisi bulunmuyor.',
              style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
            ),
          const SizedBox(height: AppSpacing.md),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              key: const Key('save_bep_unit_members'),
              onPressed: _saving
                  ? null
                  : () => _save(staff, homeroom, subjectTeachers, parents),
              icon: const Icon(Icons.save_outlined),
              label: const Text('Birimi Kaydet'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _save(
    List<SchoolStaff> staff,
    Teacher? homeroom,
    List<Teacher> subjectTeachers,
    List<(String key, String label)> parents,
  ) async {
    setState(() => _saving = true);
    try {
      final members = <BepUnitMember>[];
      int order = 0;
      final president = staff
          .where((item) => item.id == _presidentId)
          .firstOrNull;
      if (president != null) {
        members.add(
          BepUnitMember(
            studentId: widget.student.id,
            key: 'president_${president.id}',
            type: BepUnitMemberType.president,
            refId: president.id,
            name: president.fullName,
            roleLabel: BepUnitMemberType.president.roleLabel,
            sortOrder: order++,
          ),
        );
      }
      final counselor = staff
          .where((item) => item.id == _counselorId)
          .firstOrNull;
      if (counselor != null) {
        members.add(
          BepUnitMember(
            studentId: widget.student.id,
            key: 'counselor_${counselor.id}',
            type: BepUnitMemberType.counselor,
            refId: counselor.id,
            name: counselor.fullName,
            roleLabel: BepUnitMemberType.counselor.roleLabel,
            sortOrder: order++,
          ),
        );
      }
      final parentKey = _parentKey;
      if (parentKey != null) {
        final parent = parents
            .where((item) => item.$1 == parentKey)
            .firstOrNull;
        if (parent != null) {
          members.add(
            BepUnitMember(
              studentId: widget.student.id,
              key: parentKey,
              type: BepUnitMemberType.parent,
              name: parent.$2,
              roleLabel: BepUnitMemberType.parent.roleLabel,
              sortOrder: order++,
            ),
          );
        }
      }
      // Sınıf rehber öğretmeni otomatik eklenir.
      if (homeroom != null) {
        members.add(
          BepUnitMember(
            studentId: widget.student.id,
            key: 'homeroom_${homeroom.id}',
            type: BepUnitMemberType.homeroom,
            refId: homeroom.id,
            name: homeroom.fullName,
            roleLabel: BepUnitMemberType.homeroom.roleLabel,
            sortOrder: order++,
          ),
        );
      }
      // Dersine giren öğretmenler otomatik eklenir; rehber öğretmen zaten
      // eklendiyse tekrarlanmaz.
      for (final teacher in subjectTeachers.where(
        (item) => homeroom == null || item.id != homeroom.id,
      )) {
        members.add(
          BepUnitMember(
            studentId: widget.student.id,
            key: 'teacher_${teacher.id}',
            type: BepUnitMemberType.teacher,
            refId: teacher.id,
            name: teacher.fullName,
            roleLabel: BepUnitMemberType.teacher.roleLabel,
            sortOrder: order++,
          ),
        );
      }

      await ref
          .read(bepUnitMembersProvider(widget.student.id).notifier)
          .save(members);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('BEP geliştirme birimi kaydedildi.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Kaydedilemedi: $error')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
