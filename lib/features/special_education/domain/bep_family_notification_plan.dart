/// Aile bilgilendirme sıklığı.
enum BepNotificationFrequency {
  monthly,
  quarterly,
  term;

  String get label => switch (this) {
    BepNotificationFrequency.monthly => 'Aylık',
    BepNotificationFrequency.quarterly => '3 Aylık',
    BepNotificationFrequency.term => 'Dönemlik',
  };

  String get storageKey => name;

  static BepNotificationFrequency fromStorage(String value) =>
      BepNotificationFrequency.values.firstWhere(
        (item) => item.storageKey == value,
        orElse: () => BepNotificationFrequency.monthly,
      );
}

/// Aileye bilgilendirmenin yöntemi.
enum BepNotificationMethod {
  faceToFace,
  phone,
  online;

  String get label => switch (this) {
    BepNotificationMethod.faceToFace => 'Yüz Yüze',
    BepNotificationMethod.phone => 'Telefonla',
    BepNotificationMethod.online => 'Çevrimiçi Toplantı',
  };

  String get storageKey => name;

  static BepNotificationMethod fromStorage(String value) =>
      BepNotificationMethod.values.firstWhere(
        (item) => item.storageKey == value,
        orElse: () => BepNotificationMethod.faceToFace,
      );
}

/// Öğrencinin gelişimi ile ilgili aile bilgilendirme sürecinin bir satırı.
class BepFamilyNotificationPlan {
  const BepFamilyNotificationPlan({
    required this.frequency,
    required this.method,
  });

  final BepNotificationFrequency frequency;
  final BepNotificationMethod method;

  Map<String, Object?> toJson() => {
    'frequency': frequency.storageKey,
    'method': method.storageKey,
  };

  factory BepFamilyNotificationPlan.fromJson(Map<String, Object?> json) =>
      BepFamilyNotificationPlan(
        frequency: BepNotificationFrequency.fromStorage(
          json['frequency'] as String? ?? '',
        ),
        method: BepNotificationMethod.fromStorage(
          json['method'] as String? ?? '',
        ),
      );
}
