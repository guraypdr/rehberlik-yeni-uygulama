import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../settings/domain/school_staff.dart';
import '../domain/bep_meeting.dart';
import '../domain/bep_subject_decision.dart';
import '../domain/bep_unit_member.dart';
import '../domain/student_subject_need.dart';

/// Türkçe karakterlere uygun Title Case (Baş Harfler Büyük) dönüştürücü.
String toTurkishTitleCase(String? text) {
  if (text == null) return '';
  final trimmed = text.trim();
  if (trimmed.isEmpty) return '';
  return trimmed
      .split(RegExp(r'\s+'))
      .map((word) {
        if (word.isEmpty) return word;
        final lower = word
            .replaceAll('İ', 'i')
            .replaceAll('I', 'ı')
            .toLowerCase()
            .replaceAll('i\u0307', 'i');
        final characters = lower.runes.toList();
        final first = String.fromCharCode(characters.first);
        final capitalizedFirst = switch (first) {
          'i' => 'İ',
          'ı' => 'I',
          _ => first.toUpperCase(),
        };
        return '$capitalizedFirst${String.fromCharCodes(characters.skip(1))}';
      })
      .join(' ');
}

/// Katılımcı adı ve unvanını tutan yapı.
class BepAttendeeSignature {
  const BepAttendeeSignature({required this.name, required this.title});

  final String name;
  final String title;
}

/// Katılmayan birim üyeleri için tutanak açıklamasını üretir.
String buildBepAbsenceExplanation(List<String> absentMembers) {
  if (absentMembers.isEmpty) return '';
  final sentences = <String>[];
  for (final raw in absentMembers) {
    if (raw.trim().isEmpty) continue;
    final match = RegExp(r'^(.*?)\s*\((.*?)\)$').firstMatch(raw.trim());
    final name = (match?.group(1) ?? raw).trim();
    final reason = (match?.group(2) ?? 'Raporlu').trim().toLowerCase();
    sentences.add('$name $reason olduğu için toplantıya katılmamıştır.');
  }
  if (sentences.isEmpty) return '';
  return '${sentences.join(' ')} Diğer üyelerin toplantıda hazır bulunduğu '
      'görülmüştür.';
}

class BepMeetingPdf {
  const BepMeetingPdf._();

  static Future<pw.Document> build({
    required BepMeeting meeting,
    required int meetingNumber,
    List<StudentSubjectNeed> subjectNeeds = const [],
    String? schoolName,
    String? schoolAndClassroomMeasures,
    List<SchoolStaff> staff = const [],
    String? classTeacherName,
    List<BepUnitMember> unitMembers = const [],
  }) async {
    final regularFont = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Lato-Regular.ttf'),
    );
    final boldFont = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Lato-Bold.ttf'),
    );
    final document = pw.Document(
      theme: pw.ThemeData.withFont(base: regularFont, bold: boldFont),
    );
    final subjectDecisions = buildBepSubjectDecisions(subjectNeeds);
    final noExtraMeasures = hasNoExtraMeasures(schoolAndClassroomMeasures);
    final measureItems = noExtraMeasures
        ? const <String>[]
        : parseBepMeasures(schoolAndClassroomMeasures);
    final attendees = _buildAttendees(
      meeting: meeting,
      staff: staff,
      classTeacherName: classTeacherName,
      unitMembers: unitMembers,
    );
    final absenceExplanation = buildBepAbsenceExplanation(
      meeting.absentUnitMembers,
    );

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (context) => [
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.symmetric(vertical: 9),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey300,
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.Center(
              child: pw.Text(
                'BEP TOPLANTI TUTANAĞI',
                style: pw.TextStyle(
                  fontSize: 15,
                  fontWeight: pw.FontWeight.bold,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey600, width: 0.6),
            columnWidths: const {
              0: pw.FlexColumnWidth(1.2),
              1: pw.FlexColumnWidth(1),
              2: pw.FlexColumnWidth(1),
            },
            children: [
              pw.TableRow(
                children: [
                  _keyValueCell(
                    'Adı Soyadı',
                    toTurkishTitleCase(meeting.studentName),
                  ),
                  _keyValueCell('Sınıfı / Şubesi', meeting.className),
                  _keyValueCell('Öğrenci No', meeting.studentNumber),
                ],
              ),
              pw.TableRow(
                children: [
                  _keyValueCell(
                    'Doğum Tarihi',
                    _formatDate(meeting.studentBirthDate),
                  ),
                  _keyValueCell('Cinsiyeti', meeting.studentGender),
                  _keyValueCell(
                    'Toplantı Tarihi',
                    _formatDate(meeting.meetingDate),
                  ),
                ],
              ),
              pw.TableRow(
                children: [
                  _keyValueCell('Toplantı No', '$meetingNumber'),
                  _keyValueCell('', ''),
                  _keyValueCell('', ''),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 16),
          _sectionTitle('GÜNDEM MADDELERİ'),
          if (meeting.agendaItems.isEmpty)
            _emptyLine()
          else
            for (var index = 0; index < meeting.agendaItems.length; index++)
              _numberedItem(index, meeting.agendaItems[index]),
          pw.SizedBox(height: 14),
          _sectionTitle('GÜNDEM MADDELERİNİN GÖRÜŞÜLMESİ VE ALINAN KARARLAR'),
          if (meeting.agendaItems.isEmpty)
            _emptyLine()
          else
            // Tedbirler ve ders karar tabloları ayrı gündem maddesi değil;
            // ilgili maddelerin altında gösterilir. Numaralandırma gündem
            // listesiyle birebir aynıdır.
            for (var i = 0; i < meeting.agendaItems.length; i++) ...[
              _agendaDecisionBlock(
                index: i,
                agendaItem: meeting.agendaItems[i],
                decision: i < meeting.decisions.length
                    ? meeting.decisions[i]
                    : '',
                conversation: i < meeting.conversations.length
                    ? meeting.conversations[i]
                    : '',
              ),
              if (meeting.agendaItems[i] == bepRollCallAgendaItem &&
                  absenceExplanation.isNotEmpty)
                _subjectDecisionNote(absenceExplanation),
              if (meeting.agendaItems[i] == bepMeasuresAgendaItem &&
                  (noExtraMeasures || measureItems.isNotEmpty))
                noExtraMeasures
                    ? _subjectDecisionNote(bepNoExtraMeasuresText)
                    : pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          _subjectDecisionNote(bepMeasuresIntroText),
                          _nestedMeasures(measureItems),
                        ],
                      ),
              if (meeting.agendaItems[i] == bepSubjectNeedsAgendaItem &&
                  subjectNeeds.isNotEmpty)
                for (final decision in subjectDecisions) ...[
                  _subjectDecisionNote(decision.text),
                  if (decision.hasRows)
                    _subjectDecisionTable(decision)
                  else
                    _subjectDecisionNote(decision.emptyText),
                ],
              if (meeting.agendaItems[i] == bepNextMeetingAgendaItem &&
                  (meeting.nextMeetingDate?.trim().isNotEmpty ?? false))
                _subjectDecisionNote(
                  'Bir sonraki toplantı tarihi: '
                  '${_formatDate(meeting.nextMeetingDate)}',
                ),
              if (meeting.agendaItems[i] == bepFamilyNotificationAgendaItem &&
                  meeting.familyNotificationPlans.isNotEmpty)
                _familyNotificationTable(meeting.familyNotificationPlans),
              if (meeting.agendaItems[i] == bepAcademicPerformanceAgendaItem)
                _academicPerformanceTable(meeting.academicPerformance),
            ],
          pw.SizedBox(height: 20),
          _sectionTitle('KATILIMCILAR VE İMZALAR'),
          pw.SizedBox(height: 8),
          _signatureTable(attendees),
        ],
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Sayfa ${context.pageNumber} / ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
          ),
        ),
      ),
    );
    return document;
  }

  static pw.Widget _keyValueCell(String label, String value) {
    if (label.isEmpty && value.isEmpty) {
      return pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 6),
        child: pw.Text(''),
      );
    }
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 6),
      child: pw.RichText(
        text: pw.TextSpan(
          children: [
            pw.TextSpan(
              text: '$label: ',
              style: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 8.5,
              ),
            ),
            pw.TextSpan(text: value, style: const pw.TextStyle(fontSize: 8.5)),
          ],
        ),
      ),
    );
  }

  static pw.Widget _sectionTitle(String title) => pw.Container(
    width: double.infinity,
    margin: const pw.EdgeInsets.only(bottom: 8),
    padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: pw.BoxDecoration(
      color: PdfColors.grey300,
      borderRadius: pw.BorderRadius.circular(3),
    ),
    child: pw.Text(
      title,
      style: pw.TextStyle(
        fontSize: 9.5,
        fontWeight: pw.FontWeight.bold,
        letterSpacing: 0.4,
      ),
    ),
  );

  static pw.Widget _numberedItem(int index, String value) => pw.Padding(
    padding: const pw.EdgeInsets.only(left: 8, bottom: 5),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          width: 18,
          child: pw.Text(
            '${index + 1}.',
            style: const pw.TextStyle(fontSize: 9),
          ),
        ),
        pw.Expanded(
          child: pw.Text(value, style: const pw.TextStyle(fontSize: 9)),
        ),
      ],
    ),
  );

  /// Gündem maddesini numaralı başlık, kararını altında girintili metin olarak gösterir.
  static pw.Widget _agendaDecisionBlock({
    required int index,
    required String agendaItem,
    required String decision,
    String conversation = '',
  }) {
    final decisionText = decision.trim().isEmpty
        ? 'Karar kaydı bulunmuyor.'
        : 'KARAR: ${decision.trim()}';
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _numberedItem(index, agendaItem),
        if (conversation.trim().isNotEmpty)
          pw.Padding(
            padding: const pw.EdgeInsets.only(left: 26, bottom: 4),
            child: pw.Text(
              'Görüşme: ${conversation.trim()}',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey800),
            ),
          ),
        pw.Padding(
          padding: const pw.EdgeInsets.only(left: 26, bottom: 6),
          child: pw.Text(
            decisionText,
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey800),
          ),
        ),
      ],
    );
  }

  static pw.Widget _emptyLine() => pw.Padding(
    padding: const pw.EdgeInsets.only(left: 8, bottom: 5),
    child: pw.Text('-', style: const pw.TextStyle(fontSize: 9)),
  );

  /// Tedbir gündem maddesinin altında gösterilen okul/sınıf tedbirleri.
  static pw.Widget _nestedMeasures(List<String> measures) => pw.Padding(
    padding: const pw.EdgeInsets.only(left: 26, bottom: 8),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        for (final measure in measures)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 2),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('• ', style: const pw.TextStyle(fontSize: 8.5)),
                pw.Expanded(
                  child: pw.Text(
                    measure,
                    style: const pw.TextStyle(fontSize: 8.5),
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );

  /// Eğitsel performans değerlendirme tablosu (kriter / örnek / cevap).
  static pw.Widget _academicPerformanceTable(
    Map<String, BepPerformanceAnswer> answers,
  ) {
    pw.Widget cell(String text, {bool bold = false}) => pw.Padding(
      padding: const pw.EdgeInsets.all(4),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 8,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
    final sections = <String, List<BepPerformanceCriterion>>{};
    for (final item in bepAcademicPerformanceCriteria) {
      sections.putIfAbsent(item.section, () => []).add(item);
    }
    return pw.Padding(
      padding: const pw.EdgeInsets.only(left: 26, bottom: 8, top: 6),
      child: pw.Table(
        border: pw.TableBorder.all(color: PdfColors.grey600, width: 0.5),
        columnWidths: const {
          0: pw.FlexColumnWidth(2.4),
          1: pw.FlexColumnWidth(3),
          2: pw.FlexColumnWidth(1.4),
        },
        children: [
          for (final section in sections.entries) ...[
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.grey200),
              children: [cell(section.key, bold: true), cell(''), cell('')],
            ),
            for (final criterion in section.value)
              pw.TableRow(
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

  /// Aile bilgilendirme planı (sıklık / yol) tablosu.
  static pw.Widget _familyNotificationTable(
    List<BepFamilyNotificationPlan> plans,
  ) {
    pw.Widget cell(String text, {bool bold = false}) => pw.Padding(
      padding: const pw.EdgeInsets.all(5),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 8.5,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
    return pw.Padding(
      padding: const pw.EdgeInsets.only(left: 26, bottom: 8),
      child: pw.Table(
        border: pw.TableBorder.all(color: PdfColors.grey600, width: 0.5),
        columnWidths: const {
          0: pw.FlexColumnWidth(1),
          1: pw.FlexColumnWidth(1),
        },
        children: [
          pw.TableRow(
            decoration: const pw.BoxDecoration(color: PdfColors.grey300),
            children: [
              cell('Bilgilendirme sıklığı', bold: true),
              cell('Bilgilendirme yöntemi', bold: true),
            ],
          ),
          for (final plan in plans)
            pw.TableRow(
              children: [cell(plan.frequency.label), cell(plan.method.label)],
            ),
        ],
      ),
    );
  }

  /// Ders bulunmadığında kararın altına yazılan açıklama.
  static pw.Widget _subjectDecisionNote(String text) => pw.Padding(
    padding: const pw.EdgeInsets.only(left: 26, bottom: 6),
    child: pw.Text(text, style: const pw.TextStyle(fontSize: 9)),
  );

  /// Karar altındaki ders tablosu (ders adı, öğretmen(ler), ders saatleri).
  static pw.Widget _subjectDecisionTable(BepSubjectDecision decision) {
    final wide = decision.columns.length > 3;
    return pw.Padding(
      padding: const pw.EdgeInsets.only(left: 26, bottom: 8),
      child: pw.Table(
        border: pw.TableBorder.all(color: PdfColors.grey600, width: 0.5),
        columnWidths: wide
            ? const {
                0: pw.FlexColumnWidth(2.6),
                1: pw.FlexColumnWidth(2.6),
                2: pw.FlexColumnWidth(2.6),
                3: pw.FlexColumnWidth(1.6),
                4: pw.FlexColumnWidth(2),
              }
            : const {
                0: pw.FlexColumnWidth(3),
                1: pw.FlexColumnWidth(3),
                2: pw.FlexColumnWidth(1.4),
              },
        children: [
          pw.TableRow(
            decoration: const pw.BoxDecoration(color: PdfColors.grey300),
            children: [
              for (final column in decision.columns) _cell(column, bold: true),
            ],
          ),
          for (var index = 0; index < decision.rows.length; index++)
            pw.TableRow(
              decoration: index.isOdd
                  ? const pw.BoxDecoration(color: PdfColors.grey100)
                  : null,
              children: [
                for (final value in decision.rows[index]) _cell(value),
              ],
            ),
        ],
      ),
    );
  }

  static pw.Widget _cell(String value, {bool bold = false}) => pw.Padding(
    padding: const pw.EdgeInsets.all(5),
    child: pw.Text(
      value,
      style: pw.TextStyle(
        fontSize: 8.5,
        fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
      ),
    ),
  );

  static (String, String) _extractNameAndTitle(String rawName) {
    final match = RegExp(r'^(.*?)\s*\((.*?)\)$').firstMatch(rawName.trim());
    if (match != null) {
      return (match.group(1)!.trim(), match.group(2)!.trim());
    }
    return (rawName.trim(), '');
  }

  static List<BepAttendeeSignature> _buildAttendees({
    required BepMeeting meeting,
    List<SchoolStaff> staff = const [],
    String? classTeacherName,
    List<BepUnitMember> unitMembers = const [],
  }) {
    final attendees = <BepAttendeeSignature>[];
    final seen = <String>{};
    final absentNames = meeting.absentUnitMembers
        .map((raw) => _extractNameAndTitle(raw).$1.trim().toLowerCase())
        .toSet();

    void add(String name, String title) {
      final clean = name.trim();
      if (clean.isEmpty) return;
      final key = clean.toLowerCase();
      if (seen.contains(key) || absentNames.contains(key)) return;
      seen.add(key);
      attendees.add(
        BepAttendeeSignature(name: toTurkishTitleCase(clean), title: title),
      );
    }

    // 1. BEP geliştirme birimi — kayıtlı sırayla.
    final orderedMembers = [...unitMembers]
      ..sort((a, b) {
        final typeOrder = bepUnitSignatureOrder
            .indexOf(a.type)
            .compareTo(bepUnitSignatureOrder.indexOf(b.type));
        if (typeOrder != 0) return typeOrder;
        return a.sortOrder.compareTo(b.sortOrder);
      });
    for (final member in orderedMembers) {
      add(member.name, member.roleLabel);
    }

    // 2. Birimde olmayan idareci ve psikolojik danışmanlar.
    for (final raw in meeting.staffAttendees) {
      if (raw.trim().isEmpty) continue;
      final (rawName, existingTitle) = _extractNameAndTitle(raw);
      String role = existingTitle;
      if (role.isEmpty) {
        final matched = staff.where((s) {
          final sName = s.fullName.toLowerCase();
          final rName = rawName.toLowerCase();
          return sName == rName ||
              toTurkishTitleCase(s.fullName) == toTurkishTitleCase(rawName);
        }).firstOrNull;
        role = matched?.role.label ?? 'Psikolojik Danışman';
      }
      add(rawName, role);
    }

    // 3. Veliler.
    for (final raw in meeting.parentAttendees) {
      if (raw.trim().isEmpty) continue;
      final (rawName, existingTitle) = _extractNameAndTitle(raw);
      add(
        rawName,
        existingTitle.isNotEmpty
            ? existingTitle
            : BepUnitMemberType.parent.roleLabel,
      );
    }

    // 4. Öğretmenler.
    for (final raw in meeting.teacherNames) {
      if (raw.trim().isEmpty) continue;
      final (rawName, existingTitle) = _extractNameAndTitle(raw);
      String role = existingTitle;
      if (role.isEmpty) {
        final isClassTeacher =
            classTeacherName != null &&
            (rawName.toLowerCase() == classTeacherName.toLowerCase() ||
                toTurkishTitleCase(rawName) ==
                    toTurkishTitleCase(classTeacherName));
        role = isClassTeacher
            ? BepUnitMemberType.homeroom.roleLabel
            : BepUnitMemberType.teacher.roleLabel;
      }
      add(rawName, role);
    }

    return attendees;
  }

  static pw.Widget _signatureTable(List<BepAttendeeSignature> attendees) {
    final participants = attendees.isEmpty
        ? const [BepAttendeeSignature(name: '', title: '')]
        : attendees;
    final headerStyle = pw.TextStyle(
      fontSize: 8.5,
      fontWeight: pw.FontWeight.bold,
    );
    pw.Widget header(String text) => pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(text, style: headerStyle),
    );
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey500, width: 0.5),
      // İsimler ve ünvanlar hücrede dikeyde ortalanır.
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
      columnWidths: const {
        0: pw.FlexColumnWidth(2.4),
        1: pw.FlexColumnWidth(2.4),
        2: pw.FlexColumnWidth(2.2),
      },
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey300),
          children: [header('Ad Soyad'), header('Ünvanı'), header('İmza')],
        ),
        for (final participant in participants)
          pw.TableRow(
            children: [
              _signatureCell(participant),
              pw.Container(
                padding: const pw.EdgeInsets.all(8),
                alignment: pw.Alignment.centerLeft,
                child: pw.Text(
                  participant.title,
                  style: const pw.TextStyle(fontSize: 8.5),
                ),
              ),
              // İmza çizgisi hücrenin alt ortasında.
              pw.Container(
                padding: const pw.EdgeInsets.all(8),
                alignment: pw.Alignment.bottomCenter,
                child: pw.Text(
                  '____________________',
                  textAlign: pw.TextAlign.center,
                  style: const pw.TextStyle(fontSize: 8.5),
                ),
              ),
            ],
          ),
      ],
    );
  }

  static pw.Widget _signatureCell(BepAttendeeSignature attendee) =>
      pw.Container(
        height: 44,
        padding: const pw.EdgeInsets.all(8),
        alignment: pw.Alignment.centerLeft,
        child: pw.Text(
          attendee.name.isEmpty ? 'Katılımcı Adı Soyadı:' : attendee.name,
          style: const pw.TextStyle(fontSize: 8.5),
        ),
      );

  static String _formatDate(String? value) {
    if (value == null || value.isEmpty) return '-';
    final date = DateTime.tryParse(value);
    if (date == null) return value;
    return '${date.day.toString().padLeft(2, '0')}.'
        '${date.month.toString().padLeft(2, '0')}.${date.year}';
  }
}
