import 'bep_academic_performance.dart';
import 'bep_family_notification_plan.dart';

export 'bep_academic_performance.dart';
export 'bep_family_notification_plan.dart';

class BepMeeting {
  const BepMeeting({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.studentNumber,
    required this.className,
    required this.studentBirthDate,
    required this.studentGender,
    required this.meetingDate,
    required this.agendaItems,
    required this.decisions,
    required this.teacherIds,
    required this.teacherNames,
    required this.createdAt,
    this.parentAttendees = const [],
    this.staffAttendees = const [],
    this.absentUnitMembers = const [],
    this.nextMeetingDate,
    this.familyNotificationPlans = const [],
    this.academicPerformance = const {},
    this.conversations = const [],
  });

  final int id;
  final int studentId;
  final String studentName;
  final String studentNumber;
  final String className;
  final String? studentBirthDate;
  final String studentGender;
  final String meetingDate;
  final List<String> agendaItems;
  final List<String> decisions;
  final List<int> teacherIds;
  final List<String> teacherNames;

  /// Toplantıya katılan veli adları (anne ve/veya baba).
  final List<String> parentAttendees;

  /// Toplantıya katılan idareci ve psikolojik danışman adları.
  final List<String> staffAttendees;

  /// Katılmayan BEP birimi üyeleri: 'Ad Soyad (Raporlu)' biçiminde.
  final List<String> absentUnitMembers;

  /// Bir sonraki BEP toplantısı için belirlenen tarih (ISO). Gündemde ilgili
  /// madde varsa ve tarih seçilmişse dolu.
  final String? nextMeetingDate;

  /// Öğrencinin gelişimi ile ilgili aile bilgilendirme süreci planı.
  final List<BepFamilyNotificationPlan> familyNotificationPlans;

  /// Eğitsel performans değerlendirmesi: kriter anahtarı → cevap.
  final Map<String, BepPerformanceAnswer> academicPerformance;

  /// Gerçekleştirilen görüşmeler (agenda ile sıralı).
  final List<String> conversations;
  final String createdAt;
}

/// Otomatik içeriklerin (tedbirler, ders ihtiyaçları tabloları) hangi gündem
/// maddesinin altında gösterileceğini belirleyen sabitler.
const String bepMeasuresAgendaItem =
    'Öğrenciye yönelik okul ve sınıf içinde alınacak tedbirlerin görüşülmesi';
const String bepSubjectNeedsAgendaItem =
    'Destek eğitim ihtiyaçlarının değerlendirilmesi';
const String bepAcademicPerformanceAgendaItem =
    'Öğrencinin eğitsel performansının ders öğretmenleri tarafından değerlendirilmesi';
const String bepRollCallAgendaItem = 'Açılış ve Yoklama';

/// Açılış ve yoklama için görüşme alanına konan varsayılan cümle.
const String bepRollCallConversation =
    'Toplantıya katılan tüm üyelerin hazır bulunduğu görülmüş ve toplantı başlamıştır.';
const String bepNextMeetingAgendaItem =
    'Bir sonraki toplantı tarihinin belirlenmesi';
const String bepFamilyNotificationAgendaItem =
    'Öğrencinin gelişimi ile ilgili aile bilgilendirme sürecinin planlanması';

const bepMeetingAgendaItems = <String>[
  'Açılış ve Yoklama',
  'Özel eğitim değerlendirme kurulu raporunun okunması',
  bepMeasuresAgendaItem,
  'Öğrencinin eğitsel performansının ders öğretmenleri tarafından değerlendirilmesi',
  'Öğrenci ve aile beklentilerinin alınması',
  bepSubjectNeedsAgendaItem,
  'Öğrencinin gelişimi ile ilgili aile bilgilendirme sürecinin planlanması',
  'Bir sonraki toplantı tarihinin belirlenmesi',
];

/// "Ek tedbir gerekmiyor" hazır cümlesi. Bu cümle kayıtlıysa başka tedbir
/// eklenemez; tutanakta yalnızca bu cümle gösterilir.
const String bepNoExtraMeasuresText =
    'Öğrenciye yönelik ek tedbir alınmasına ihtiyaç duyulmamıştır.';

/// Tutanakta tedbir listesinin üzerinde yazılan giriş cümlesi.
const String bepMeasuresIntroText =
    'Öğrenciye yönelik okul ve sınıf içinde aşağıdaki tedbirlerin alınması '
    'kararlaştırılmıştır.';

bool hasNoExtraMeasures(String? text) =>
    (text ?? '').trim().contains(bepNoExtraMeasuresText);

/// Hazır cümle varsa diğer tedbirleri atar; aksi halde metni temizler.
String sanitizeBepMeasures(String? text) {
  if (hasNoExtraMeasures(text)) return bepNoExtraMeasuresText;
  return (text ?? '').trim();
}

/// Öğrenciye ait okul/sınıf tedbirlerini gösterim için satırlara ayırır.
List<String> parseBepMeasures(String? text) {
  if (text == null) return const [];
  final trimmed = text.trim();
  if (trimmed.isEmpty) return const [];
  final separator = trimmed.contains('\n') ? '\n' : ',';
  return trimmed
      .split(separator)
      .map((part) => part.trim().replaceFirst(RegExp(r'^[•\-\*]\s*'), ''))
      .where((part) => part.isNotEmpty)
      .toList();
}

/// Her gündem maddesine karşılık gelen varsayılan karar/not önerisi.
/// [bepMeetingAgendaItems] ile aynı sırada olmalıdır.
const bepMeetingDecisionHints = <String>[
  'Toplantıya katılan tüm üyelerin hazır bulunduğu görülmüş ve toplantı başlamıştır.',
  'Öğrencinin, RAM Özel Eğitim Değerlendirme Kurulu Raporu doğrultusunda tam zamanlı kaynaştırma/bütünleştirme yoluyla eğitim almasına ve öğrencinin eğitim ihtiyaçları doğrultusunda BEP hazırlanmasına karar verilmiştir.',
  'Öğrenciye yönelik okul ve sınıf içinde alınacak tedbirler görüşülmüş ve karara bağlanmıştır.',
  'Öğrencinin eğitsel performansı aşağıdaki tabloda belirtilmiştir.',
  'Öğrenci ve aile beklentileri dinlenerek kayıt altına alınmıştır.',
  'Öğrencinin destek eğitim ihtiyaçları değerlendirilerek gerekli planlamalar yapılmıştır.',
  'Öğrencinin gelişimine yönelik aile bilgilendirme süreci planlanmıştır.',
  'Bir sonraki BEP toplantı tarihi belirlenmiştir.',
];
