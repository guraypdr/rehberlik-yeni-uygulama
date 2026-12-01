# Rehberlik

Rehberlik ve psikolojik danışmanlık iş takip uygulaması (Windows masaüstü).
Her okul/kurulum veritabanı tek bir `.rdb` dosyasında tutulur; uygulama açılırken
son kullanılan dosya hatırlanır veya hoş geldin ekranından yeni dosya oluşturulur.

## Modüller

| Modül | İçerik |
| --- | --- |
| **Ana Sayfa** | Genel bakış ve kısayollar |
| **Öğrenciler** | Kayıt, öğrenci profili, bilgi formu, görüşmeler, Excel'den toplu yükleme |
| **Özel Eğitim** | Öğrenci bazlı ders ihtiyaçları, destek eğitimi planı, muafiyetler ve BEP toplantı tutanakları |
| **Sınıflar** | Sınıf ve şube yönetimi, ders takibi, sınıf/okul risk haritaları ve PDF çıktıları |
| **Öğretmenler** | Öğretmen kayıtları, branş bilgileri ve Excel'den toplu yükleme |
| **Yapılacaklar** | Görev ekleme, tamamlama ve silme |
| **Ayarlar** | Okul profili, personel (idareci/psikolojik danışman) listesi ve tema rengi |

İlk açılışta okul profili ve danışman adı **Kurulum** sihirbazıyla alınır.

## BEP toplantı tutanakları

Tutanak, gündem maddesi başına yazılan görüşme/karar notlarıyla oluşturulur.
`decisions[i]` değeri `agendaItems[i]` maddesinin kararıdır; gündem ve karar
listeleri aynı sırayı korur. Varsayılan gündem maddeleri için öneri metinleri
`bepMeetingDecisionHints` sabitinde tanımlıdır.

Öğrencinin okul/sınıf içinde alınacak tedbirleri **"Öğrenciye yönelik okul ve
sınıf içinde alınacak tedbirlerin görüşülmesi"** maddesinin; ders ihtiyaçlarından
üretilen karar tabloları ise **"Destek eğitim ihtiyaçlarının değerlendirilmesi"**
maddesinin altında gösterilir. Bu içerikler ayrı bir gündem maddesi olarak
eklenmez; aynı yerleşim toplantı ekleme sihirbazında, toplantı listesinde,
öğrenci profilinde ve yazdırılan tutanakta kullanılır.

Tedbir kaydı varsa tutanakta *"Öğrenciye yönelik okul ve sınıf içinde aşağıdaki
tedbirlerin alınması kararlaştırılmıştır."* cümlesi yazılır ve tedbirler altında
sıralanır. **"Öğrenciye yönelik ek tedbir alınmasına ihtiyaç duyulmamıştır."**
hazır cümlesi işaretlendiğinde başka tedbir eklenemez; tutanakta yalnızca bu
cümle gösterilir.

## BEP geliştirme birimi

Özel eğitim öğrencisi profilinde öğrenci bazlı bir **BEP geliştirme birimi**
tanımlanır. Öğrencinin dersine giren öğretmenler ve sınıfın rehber öğretmeni
birime otomatik eklenir; birim başkanı okul idarecilerinden, psikolojik
danışman okul danışmanlarından açılır listeden seçilir. Sınıf rehber
öğretmeni bilgisi danışmanın altında seçilmeye kapalı gösterilir. Anne/baba
dan öğrenci velisi açılır listeden seçilir.

Birim üyeleri **BEP toplantısı ekleme** diyaloğundaki katılımcılara varsayılan
olarak katılmış durumda eklenir. Katılmayan üyeler işaretlenip nedeni
(Raporlu / İzinli) seçildiğinde tutanakta açıklama yazılır ve ilgili kişi imza
tablosundan çıkarılır.

"Bir sonraki toplantı tarihinin belirlenmesi" gündemi varsa bir sonraki BEP
toplantısı için tarih seçilir. "Öğrencinin gelişimi ile ilgili aile
bilgilendirme sürecinin planlanması" gündemi için sıklık (Aylık / 3 Aylık /
Dönemlik) ve yol (Yüz Yüze / Telefonla / Çevrimiçi Toplantı) içeren dinamik
aile bilgilendirme tablosu kullanılır.

Tutanak sonundaki imza tablosu **Ad Soyad / Ünvanı /
İmza** sütunlarından oluşur; sıralama birim başkanı, veli, sınıf rehber
öğretmeni, psikolojik danışman ve ders öğretmenleri şeklindedir.

## Çalıştırma

```powershell
flutter pub get
flutter run -d windows
```

## Kontrol

```powershell
flutter analyze
flutter test
dart format --output=none --set-exit-if-changed lib test
```

## Veritabanı

SQLite (`sqflite_common_ffi`), şema sürümü **22**. Migration'lar
`lib/core/database/app_database.dart` içindeki `onUpgrade` zincirinde toplanır;
eski dosyalar açılışta otomatik yükseltilir.

## Klasör yapısı

```
lib/
  main.dart                 Uygulama girişi (sqflite FFI + SharedPreferences)
  app/                      Kök widget ve go_router yapılandırması
  core/
    database/               AppDatabase ve migration'lar
    providers/              Oturum ve tema provider'ları
    session/                Son açılan dosya kaydı
    theme/                  Renk, tema ve tipografi
  shared/
    layout/                 Uygulama kabuğu ve üst bar
    navigation/             Modül listesi (yeni modül ekleme noktası)
    widgets/                Ortak arayüz parçaları
  features/
    <modül>/data/           DAO ve PDF üretimi
    <modül>/domain/         Modeller ve iş kuralları
    <modül>/presentation/   Sayfalar, provider'lar ve bileşenler
```

Yeni modül eklemek için `lib/shared/navigation/app_navigation.dart` içindeki
`appDestinations` listesine bir `AppDestination` eklemek yeterlidir.
