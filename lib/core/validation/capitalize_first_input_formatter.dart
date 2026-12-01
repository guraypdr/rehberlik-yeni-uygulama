import 'package:flutter/services.dart';

/// Tüm giriş alanlarında otomatik baş harf büyütme.
///
/// Girdinin ilk harfi Türkçe kurallarına göre büyütülür (`i`→`İ`, `ı`→`I`,
/// `ş`→`Ş`, `ç`→`Ç`, `ğ`→`Ğ`, `ö`→`Ö`, `ü`→`Ü`); kalan karakterler korunur.
/// Boş metin ve sayısal girişler etkilenmez.
class CapitalizeFirstInputFormatter extends TextInputFormatter {
  const CapitalizeFirstInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.isEmpty) return newValue;
    final capitalized = capitalizeFirstTurkish(text);
    if (capitalized == text) return newValue;
    return newValue.copyWith(text: capitalized);
  }

  /// İlk karakteri Türkçe'ye göre büyük harfe çevirir.
  static String capitalizeFirstTurkish(String value) {
    if (value.isEmpty) return value;
    // E-posta/URL gibi teknik girişlerde ilk harf büyütülmez.
    if (value.contains('@') || value.contains('://')) return value;
    final first = value.substring(0, 1);
    if (!_letter.hasMatch(first)) return value;
    final upper = _upperCaseFirst(first);
    if (value.length == 1) return upper;
    return '$upper${value.substring(1)}';
  }

  static final RegExp _letter = RegExp(r'\p{L}', unicode: true);

  static String _upperCaseFirst(String c) => switch (c) {
    'i' => 'İ',
    'ı' => 'I',
    'ş' => 'Ş',
    'ç' => 'Ç',
    'ğ' => 'Ğ',
    'ö' => 'Ö',
    'ü' => 'Ü',
    _ => c.toUpperCase(),
  };
}
