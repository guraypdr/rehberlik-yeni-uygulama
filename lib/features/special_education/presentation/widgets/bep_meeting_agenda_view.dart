import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/bep_meeting_pdf.dart';
import '../../domain/bep_meeting.dart';
import '../../domain/student_subject_need.dart';
import '../student_subject_needs_provider.dart';
import 'bep_subject_decisions_section.dart';

/// BEP toplantısının gündem maddelerini kararlarıyla birlikte, otomatik
/// içerikleri de ilgili gündem maddelerinin altında gösterir.
///
/// Okul/sınıf tedbirleri "tedbirlerin görüşülmesi" maddesinin, ders ihtiyaçları
/// tabloları ise "destek eğitim ihtiyaçlarının değerlendirilmesi" maddesinin
/// altına yerleştirilir; ayrı bir gündem maddesi oluşturulmaz.
class BepMeetingAgendaView extends ConsumerWidget {
  const BepMeetingAgendaView({
    super.key,
    required this.meeting,
    required this.measures,
  });

  final BepMeeting meeting;

  /// Öğrencinin `schoolAndClassroomMeasures` alanı.
  final String measures;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final needs =
        ref.watch(studentSubjectNeedsProvider(meeting.studentId)).valueOrNull ??
        const <StudentSubjectNeed>[];
    final noExtraMeasures = hasNoExtraMeasures(measures);
    final measureItems = noExtraMeasures
        ? const <String>[]
        : parseBepMeasures(measures);
    final textTheme = Theme.of(context).textTheme;
    final absenceExplanation = buildBepAbsenceExplanation(
      meeting.absentUnitMembers,
    );

    if (meeting.agendaItems.isEmpty) {
      return const Padding(
        key: Key('bep_meeting_agenda_empty'),
        padding: EdgeInsets.only(bottom: AppSpacing.sm),
        child: Text('Gündem kaydı bulunmuyor.'),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var index = 0; index < meeting.agendaItems.length; index++)
          Padding(
            key: Key('bep_agenda_block_$index'),
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${index + 1}. ${meeting.agendaItems[index]}',
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                if (index < meeting.conversations.length &&
                    meeting.conversations[index].trim().isNotEmpty)
                  Padding(
                    key: Key('bep_agenda_conversation_$index'),
                    padding: const EdgeInsets.only(
                      left: AppSpacing.lg,
                      bottom: AppSpacing.xs,
                    ),
                    child: Text(
                      'Görüşme: ${meeting.conversations[index].trim()}',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                Padding(
                  key: Key('bep_agenda_decision_$index'),
                  padding: const EdgeInsets.only(left: AppSpacing.lg),
                  child: Text(
                    index < meeting.decisions.length &&
                            meeting.decisions[index].trim().isNotEmpty
                        ? 'KARAR: ${meeting.decisions[index].trim()}'
                        : 'Karar kaydı bulunmuyor.',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                if (meeting.agendaItems[index] == bepRollCallAgendaItem &&
                    absenceExplanation.isNotEmpty)
                  Padding(
                    key: const Key('bep_agenda_absence'),
                    padding: const EdgeInsets.only(
                      left: AppSpacing.lg,
                      top: AppSpacing.xs,
                    ),
                    child: Text(
                      absenceExplanation,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                if (meeting.agendaItems[index] == bepMeasuresAgendaItem &&
                    (noExtraMeasures || measureItems.isNotEmpty))
                  Padding(
                    key: Key('bep_agenda_measures_$index'),
                    padding: const EdgeInsets.only(
                      left: AppSpacing.lg,
                      top: AppSpacing.xs,
                    ),
                    child: noExtraMeasures
                        ? Text(
                            bepNoExtraMeasuresText,
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textMuted,
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                bepMeasuresIntroText,
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              for (final measure in measureItems)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 2),
                                  child: Text(
                                    '• $measure',
                                    style: textTheme.bodySmall,
                                  ),
                                ),
                            ],
                          ),
                  ),
                if (meeting.agendaItems[index] == bepNextMeetingAgendaItem &&
                    (meeting.nextMeetingDate?.trim().isNotEmpty ?? false))
                  Padding(
                    key: const Key('bep_agenda_next_meeting_date'),
                    padding: const EdgeInsets.only(
                      left: AppSpacing.lg,
                      top: AppSpacing.xs,
                    ),
                    child: Text(
                      'Bir sonraki toplantı tarihi: '
                      '${_formatDateText(meeting.nextMeetingDate)}',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                if (meeting.agendaItems[index] ==
                        bepFamilyNotificationAgendaItem &&
                    meeting.familyNotificationPlans.isNotEmpty)
                  Padding(
                    key: const Key('bep_agenda_family_notification'),
                    padding: const EdgeInsets.only(
                      left: AppSpacing.lg,
                      top: AppSpacing.sm,
                    ),
                    child: _FamilyPlanTable(
                      plans: meeting.familyNotificationPlans,
                    ),
                  ),
                if (meeting.agendaItems[index] ==
                    bepAcademicPerformanceAgendaItem)
                  Padding(
                    key: const Key('bep_agenda_academic_performance'),
                    padding: const EdgeInsets.only(
                      left: AppSpacing.lg,
                      top: AppSpacing.sm,
                    ),
                    child: _PerformanceTable(
                      answers: meeting.academicPerformance,
                    ),
                  ),
                if (meeting.agendaItems[index] == bepSubjectNeedsAgendaItem &&
                    needs.isNotEmpty)
                  Padding(
                    key: Key('bep_agenda_subject_needs_$index'),
                    padding: const EdgeInsets.only(
                      left: AppSpacing.lg,
                      top: AppSpacing.sm,
                    ),
                    child: BepSubjectDecisionsSection(
                      needs: needs,
                      embedded: true,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

String _formatDateText(String? value) {
  if (value == null || value.isEmpty) return '-';
  final date = DateTime.tryParse(value);
  if (date == null) return value;
  return '${date.day.toString().padLeft(2, '0')}.'
      '${date.month.toString().padLeft(2, '0')}.${date.year}';
}

class _PerformanceTable extends StatelessWidget {
  const _PerformanceTable({required this.answers});

  final Map<String, BepPerformanceAnswer> answers;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final sections = <String, List<BepPerformanceCriterion>>{};
    for (final item in bepAcademicPerformanceCriteria) {
      sections.putIfAbsent(item.section, () => []).add(item);
    }
    Widget cell(String text, {bool bold = false}) => Padding(
      padding: const EdgeInsets.all(5),
      child: Text(
        text,
        style: textTheme.bodySmall?.copyWith(
          fontWeight: bold ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
    );
    return SingleChildScrollView(
      child: Table(
        border: TableBorder.all(color: Theme.of(context).dividerColor),
        columnWidths: const {
          0: FlexColumnWidth(2.4),
          1: FlexColumnWidth(3),
          2: FlexColumnWidth(1.4),
        },
        children: [
          for (final section in sections.entries) ...[
            TableRow(
              decoration: const BoxDecoration(color: Color(0xFFE2E8F0)),
              children: [cell(section.key, bold: true), cell(''), cell('')],
            ),
            for (final criterion in section.value)
              TableRow(
                children: [
                  cell(criterion.criterion),
                  cell(criterion.example),
                  cell(
                    (answers[criterion.key] ?? BepPerformanceAnswer.gorulenmedi)
                        .label,
                  ),
                ],
              ),
          ],
        ],
      ),
    );
  }
}

class _FamilyPlanTable extends StatelessWidget {
  const _FamilyPlanTable({required this.plans});

  final List<BepFamilyNotificationPlan> plans;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    Widget cell(String text, {bool bold = false}) => Padding(
      padding: const EdgeInsets.all(8),
      child: Text(
        text,
        style: textTheme.bodySmall?.copyWith(
          fontWeight: bold ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
    );
    return Table(
      border: TableBorder.all(color: Theme.of(context).dividerColor),
      columnWidths: const {0: FlexColumnWidth(1), 1: FlexColumnWidth(1)},
      children: [
        TableRow(
          decoration: const BoxDecoration(color: Color(0xFFF1F5F9)),
          children: [
            cell('Bilgilendirme sıklığı', bold: true),
            cell('Bilgilendirme yöntemi', bold: true),
          ],
        ),
        for (final plan in plans)
          TableRow(
            children: [cell(plan.frequency.label), cell(plan.method.label)],
          ),
      ],
    );
  }
}
