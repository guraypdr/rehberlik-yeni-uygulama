import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/bep_subject_decision.dart';
import '../../domain/student_subject_need.dart';

/// Öğrencinin ders ihtiyaçlarından otomatik üretilen BEP kararlarını ve
/// ders tablolarını gösterir.
///
/// Veriler her çizimde güncel ders ihtiyaçlarından okunduğu için uygulama
/// içinde ders bilgileri değiştiğinde kararlar da değişir.
class BepSubjectDecisionsSection extends StatelessWidget {
  const BepSubjectDecisionsSection({
    super.key,
    required this.needs,
    this.embedded = false,
  });

  final List<StudentSubjectNeed> needs;

  /// Gündem maddesinin altında gösterildiğinde gereksiz başlık ve açıklama
  /// tekrarını kaldırır.
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    if (needs.isEmpty) return const SizedBox.shrink();

    final decisions = buildBepSubjectDecisions(needs);
    final textTheme = Theme.of(context).textTheme;

    return Column(
      key: const Key('bep_subject_decisions'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!embedded) ...[
          Text(
            'Öğrencinin Ders Durumuna Göre Kararlar',
            style: textTheme.titleSmall,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Bu kararlar öğrencinin ders ihtiyaçlarından otomatik oluşturulur ve '
            'ders bilgileri güncellendiğinde birlikte güncellenir.',
            style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
          ),
        ],
        for (var index = 0; index < decisions.length; index++)
          Padding(
            key: Key(
              embedded
                  ? 'bep_agenda_subject_decision_$index'
                  : 'bep_subject_decision_$index',
            ),
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${index + 1}. ${decisions[index].text}'),
                const SizedBox(height: AppSpacing.xs),
                if (decisions[index].hasRows)
                  _table(decisions[index])
                else
                  Text(
                    decisions[index].emptyText,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _table(BepSubjectDecision decision) {
    final compact = decision.columns.length > 3;
    return Table(
      border: TableBorder.all(color: AppColors.surfaceMuted),
      columnWidths: _columnWidths(decision.columns.length),
      children: [
        TableRow(
          decoration: const BoxDecoration(color: AppColors.surfaceMuted),
          children: [
            for (final column in decision.columns)
              _cell(column, bold: true, compact: compact),
          ],
        ),
        for (final row in decision.rows)
          TableRow(
            children: [for (final value in row) _cell(value, compact: compact)],
          ),
      ],
    );
  }

  static Map<int, TableColumnWidth> _columnWidths(int columns) => columns > 3
      ? const {
          0: FlexColumnWidth(2.6),
          1: FlexColumnWidth(2.6),
          2: FlexColumnWidth(2.6),
          3: FlexColumnWidth(1.6),
          4: FlexColumnWidth(2),
        }
      : const {
          0: FlexColumnWidth(3),
          1: FlexColumnWidth(3),
          2: FlexColumnWidth(1.4),
        };

  Widget _cell(String value, {bool bold = false, bool compact = false}) =>
      Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Text(
          value,
          style: TextStyle(
            fontSize: compact ? 11.5 : 13,
            fontWeight: bold ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      );
}
