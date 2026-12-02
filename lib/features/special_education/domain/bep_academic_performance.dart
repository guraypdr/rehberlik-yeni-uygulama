/// Eğitsel performans değerlendirmesi için cevap seçeneği.
enum BepPerformanceAnswer {
  evet,
  hayir,
  gorulenmedi;

  String get label => switch (this) {
    BepPerformanceAnswer.evet => 'Evet',
    BepPerformanceAnswer.hayir => 'Hayır',
    BepPerformanceAnswer.gorulenmedi => 'Gözlemlenmedi',
  };

  String get storageKey => name;

  static BepPerformanceAnswer fromStorage(String value) =>
      BepPerformanceAnswer.values.firstWhere(
        (item) => item.storageKey == value,
        orElse: () => BepPerformanceAnswer.gorulenmedi,
      );
}

/// Bir değerlendirme kriteri: bölüm + kriter + örnek performans ifadesi.
class BepPerformanceCriterion {
  const BepPerformanceCriterion({
    required this.section,
    required this.criterion,
    required this.example,
  });

  final String section;
  final String criterion;
  final String example;

  /// Kayıt için kararlı anahtar.
  String get key => '$section::$criterion';
}

/// 4. gündem maddesine bağlı eğitsel performans kriterleri (8 bölüm).
const List<BepPerformanceCriterion> bepAcademicPerformanceCriteria = [
  // 1. Okuma becerileri
  BepPerformanceCriterion(
    section: 'Okuma becerileri',
    criterion: 'Okuma akıcılığı',
    example: 'Takılarak ve yavaş okuyabiliyor.',
  ),
  BepPerformanceCriterion(
    section: 'Okuma becerileri',
    criterion: 'Kelime tanıma',
    example: 'Bazı kelimeleri tanımakta güçlük çekiyor.',
  ),
  BepPerformanceCriterion(
    section: 'Okuma becerileri',
    criterion: 'Heceleme',
    example: 'Kelimeleri heceleyerek okuyor.',
  ),
  BepPerformanceCriterion(
    section: 'Okuma becerileri',
    criterion: 'Sesli okuma',
    example: 'Sesli okurken sık sık duraksıyor.',
  ),
  BepPerformanceCriterion(
    section: 'Okuma becerileri',
    criterion: 'Okuduğunu anlama',
    example: 'Okuduğu metnin içeriğini anlamakta güçlük çekiyor.',
  ),
  BepPerformanceCriterion(
    section: 'Okuma becerileri',
    criterion: 'Noktalama işaretleri',
    example: 'Noktalama işaretlerine dikkat etmeden okuyor.',
  ),
  BepPerformanceCriterion(
    section: 'Okuma becerileri',
    criterion: 'Satır takibi',
    example: 'Okurken satırları takip etmekte zorlanıyor.',
  ),
  // 2. Yazma becerileri
  BepPerformanceCriterion(
    section: 'Yazma becerileri',
    criterion: 'Harf yazımı',
    example: 'Harfleri yazarken şekil ve yön hataları yapıyor.',
  ),
  BepPerformanceCriterion(
    section: 'Yazma becerileri',
    criterion: 'Yazım kuralları',
    example: 'Yazım ve imla kurallarına dikkat etmekte zorlanıyor.',
  ),
  BepPerformanceCriterion(
    section: 'Yazma becerileri',
    criterion: 'Dikte',
    example: 'Duyduğu kelimeleri yazarken hata yapıyor.',
  ),
  BepPerformanceCriterion(
    section: 'Yazma becerileri',
    criterion: 'Yazı okunaklılığı',
    example: 'Yazısı düzensiz ve okunması güç.',
  ),
  BepPerformanceCriterion(
    section: 'Yazma becerileri',
    criterion: 'Yazma hızı',
    example: 'Yazma etkinliklerini tamamlamakta yavaş kalıyor.',
  ),
  BepPerformanceCriterion(
    section: 'Yazma becerileri',
    criterion: 'Cümle oluşturma',
    example: 'Anlamlı cümleler oluşturmakta güçlük çekiyor.',
  ),
  BepPerformanceCriterion(
    section: 'Yazma becerileri',
    criterion: 'Tahtadan geçirme',
    example: 'Tahtadaki yazıları defterine aktarmakta zorlanıyor.',
  ),
  // 3. Matematik becerileri
  BepPerformanceCriterion(
    section: 'Matematik becerileri',
    criterion: 'Sayı tanıma',
    example: 'Sayıları tanımakta ve ayırt etmekte güçlük çekiyor.',
  ),
  BepPerformanceCriterion(
    section: 'Matematik becerileri',
    criterion: 'Sayma',
    example: 'İleriye ve geriye doğru saymada zorlanıyor.',
  ),
  BepPerformanceCriterion(
    section: 'Matematik becerileri',
    criterion: 'Sayı yazma',
    example: 'Sayıları yazarken karıştırıyor.',
  ),
  BepPerformanceCriterion(
    section: 'Matematik becerileri',
    criterion: 'Dört işlem',
    example:
        'Toplama ve çıkarma işlemlerini yapabiliyor ancak çarpma ve bölmede zorlanıyor.',
  ),
  BepPerformanceCriterion(
    section: 'Matematik becerileri',
    criterion: 'İşlem becerisi',
    example: 'Matematiksel işlemleri gerçekleştirirken sık sık hata yapıyor.',
  ),
  BepPerformanceCriterion(
    section: 'Matematik becerileri',
    criterion: 'Problem çözme',
    example:
        'Matematik problemlerini anlamakta ve çözüm yolu bulmakta zorlanıyor.',
  ),
  BepPerformanceCriterion(
    section: 'Matematik becerileri',
    criterion: 'İşlem basamakları',
    example: 'İşlemlerin sırasını takip etmekte güçlük çekiyor.',
  ),
  BepPerformanceCriterion(
    section: 'Matematik becerileri',
    criterion: 'Matematiksel kavramlar',
    example:
        'Büyük-küçük, az-çok, önce-sonra gibi kavramları ayırt etmekte zorlanıyor.',
  ),
  // 4. Dikkat ve konsantrasyon
  BepPerformanceCriterion(
    section: 'Dikkat ve konsantrasyon',
    criterion: 'Dikkatini sürdürme',
    example: 'Dikkatini etkinlik boyunca sürdürmekte zorlanıyor.',
  ),
  BepPerformanceCriterion(
    section: 'Dikkat ve konsantrasyon',
    criterion: 'Dikkatini toplama',
    example: 'Dikkati kolaylıkla dağılıyor.',
  ),
  BepPerformanceCriterion(
    section: 'Dikkat ve konsantrasyon',
    criterion: 'Derse katılım',
    example: 'Ders sırasında dikkatini derse vermekte güçlük çekiyor.',
  ),
  BepPerformanceCriterion(
    section: 'Dikkat ve konsantrasyon',
    criterion: 'Yönerge takibi',
    example: 'Verilen yönergeleri takip etmekte zorlanıyor.',
  ),
  BepPerformanceCriterion(
    section: 'Dikkat ve konsantrasyon',
    criterion: 'İşe odaklanma',
    example: 'Başladığı etkinliğe odaklanmakta güçlük çekiyor.',
  ),
  BepPerformanceCriterion(
    section: 'Dikkat ve konsantrasyon',
    criterion: 'Dikkatsizlik',
    example: 'Etkinlikleri yaparken dikkatsizlik kaynaklı hatalar yapıyor.',
  ),
  // 5. Hafıza ve öğrenme becerileri
  BepPerformanceCriterion(
    section: 'Hafıza ve öğrenme becerileri',
    criterion: 'Öğrenilenleri hatırlama',
    example: 'Öğrendiği bilgileri hatırlamakta zorlanıyor.',
  ),
  BepPerformanceCriterion(
    section: 'Hafıza ve öğrenme becerileri',
    criterion: 'Kısa süreli hafıza',
    example: 'Kısa süre önce verilen bilgileri hatırlamakta güçlük çekiyor.',
  ),
  BepPerformanceCriterion(
    section: 'Hafıza ve öğrenme becerileri',
    criterion: 'Bilgiyi akılda tutma',
    example: 'Öğrenilen bilgileri uzun süre akılda tutmakta zorlanıyor.',
  ),
  BepPerformanceCriterion(
    section: 'Hafıza ve öğrenme becerileri',
    criterion: 'Tekrar ihtiyacı',
    example:
        'Öğrenilen bilgilerin kalıcı olması için sık sık tekrara ihtiyaç duyuyor.',
  ),
  BepPerformanceCriterion(
    section: 'Hafıza ve öğrenme becerileri',
    criterion: 'Yeni bilgi öğrenme',
    example: 'Yeni bilgileri öğrenmek için daha fazla zamana ihtiyaç duyuyor.',
  ),
  BepPerformanceCriterion(
    section: 'Hafıza ve öğrenme becerileri',
    criterion: 'Öğrenilenleri kullanma',
    example: 'Öğrendiği bilgileri farklı durumlara aktarmakta zorlanıyor.',
  ),
  // 6. Anlama ve ifade etme becerileri
  BepPerformanceCriterion(
    section: 'Anlama ve ifade etme becerileri',
    criterion: 'Sözel yönergeleri anlama',
    example: 'Sözel yönergeleri anlamakta güçlük çekiyor.',
  ),
  BepPerformanceCriterion(
    section: 'Anlama ve ifade etme becerileri',
    criterion: 'Soru anlama',
    example: 'Sorulan soruları anlamakta ve uygun cevap vermekte zorlanıyor.',
  ),
  BepPerformanceCriterion(
    section: 'Anlama ve ifade etme becerileri',
    criterion: 'Kendini ifade etme',
    example: 'Düşüncelerini sözel olarak ifade etmekte zorlanıyor.',
  ),
  BepPerformanceCriterion(
    section: 'Anlama ve ifade etme becerileri',
    criterion: 'Kelime dağarcığı',
    example:
        'Kelime dağarcığı sınırlı olduğu için kendini ifade etmekte güçlük çekiyor.',
  ),
  BepPerformanceCriterion(
    section: 'Anlama ve ifade etme becerileri',
    criterion: 'Olayları anlatma',
    example:
        'Yaşadığı olayları sıralı ve anlamlı şekilde anlatmakta zorlanıyor.',
  ),
  BepPerformanceCriterion(
    section: 'Anlama ve ifade etme becerileri',
    criterion: 'Dinleme',
    example:
        'Karşısındaki kişiyi dinlemekte ve anlatılanları takip etmekte zorlanıyor.',
  ),
  // 7. Sosyal ve duygusal beceriler
  BepPerformanceCriterion(
    section: 'Sosyal ve duygusal beceriler',
    criterion: 'Arkadaş ilişkileri',
    example: 'Arkadaşlarıyla iletişim kurmakta zorlanıyor.',
  ),
  BepPerformanceCriterion(
    section: 'Sosyal ve duygusal beceriler',
    criterion: 'Grup çalışmalarına katılım',
    example: 'Grup çalışmalarına katılmakta isteksiz davranıyor.',
  ),
  BepPerformanceCriterion(
    section: 'Sosyal ve duygusal beceriler',
    criterion: 'İletişim kurma',
    example: 'Öğretmenleriyle iletişim kurmakta çekingen davranıyor.',
  ),
  BepPerformanceCriterion(
    section: 'Sosyal ve duygusal beceriler',
    criterion: 'Duygularını ifade etme',
    example: 'Duygularını ifade etmekte güçlük çekiyor.',
  ),
  BepPerformanceCriterion(
    section: 'Sosyal ve duygusal beceriler',
    criterion: 'Kurallara uyma',
    example: 'Sınıf ve okul kurallarına uymakta zaman zaman zorlanıyor.',
  ),
  BepPerformanceCriterion(
    section: 'Sosyal ve duygusal beceriler',
    criterion: 'Özgüven',
    example:
        'Akademik etkinliklere katılım konusunda kendine güvenmekte zorlanıyor.',
  ),
  BepPerformanceCriterion(
    section: 'Sosyal ve duygusal beceriler',
    criterion: 'Problem çözme',
    example: 'Arkadaşlarıyla yaşadığı sorunları çözmekte zorlanıyor.',
  ),
  // 8. Öğrenme ve çalışma alışkanlıkları
  BepPerformanceCriterion(
    section: 'Öğrenme ve çalışma alışkanlıkları',
    criterion: 'Derse katılım',
    example: 'Ders etkinliklerine katılımı sınırlı düzeyde.',
  ),
  BepPerformanceCriterion(
    section: 'Öğrenme ve çalışma alışkanlıkları',
    criterion: 'Ödev sorumluluğu',
    example: 'Verilen ödevleri düzenli olarak tamamlayamıyor.',
  ),
  BepPerformanceCriterion(
    section: 'Öğrenme ve çalışma alışkanlıkları',
    criterion: 'Görev tamamlama',
    example: 'Başladığı çalışmaları tamamlamakta zorlanıyor.',
  ),
  BepPerformanceCriterion(
    section: 'Öğrenme ve çalışma alışkanlıkları',
    criterion: 'Çalışma hızı',
    example:
        'Verilen çalışmaları tamamlamak için daha fazla zamana ihtiyaç duyuyor.',
  ),
  BepPerformanceCriterion(
    section: 'Öğrenme ve çalışma alışkanlıkları',
    criterion: 'Bağımsız çalışma',
    example: 'Çalışmalarını bağımsız olarak yürütmekte zorlanıyor.',
  ),
  BepPerformanceCriterion(
    section: 'Öğrenme ve çalışma alışkanlıkları',
    criterion: 'Yardım ihtiyacı',
    example:
        'Akademik etkinliklerde öğretmen desteğine sık sık ihtiyaç duyuyor.',
  ),
  BepPerformanceCriterion(
    section: 'Öğrenme ve çalışma alışkanlıkları',
    criterion: 'Materyal kullanımı',
    example: 'Ders araç ve gereçlerini düzenli kullanmakta zorlanıyor.',
  ),
];
