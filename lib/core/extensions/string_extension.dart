/// String için extension metodları
extension StringExtension on String {
  /// İlk harfi büyük yap
  String get capitalize {
    if (isEmpty) return this;
    return '${this[0].toUpperCase()}${substring(1).toLowerCase()}';
  }

  /// Her kelimenin ilk harfini büyük yap
  String get titleCase {
    if (isEmpty) return this;
    return split(' ').map((word) => word.capitalize).join(' ');
  }

  /// Null veya boş mu kontrolü
  bool get isNullOrEmpty => isEmpty;

  /// Null veya boş değil mi kontrolü
  bool get isNotNullOrEmpty => isNotEmpty;

  /// Email formatı kontrolü
  bool get isValidEmail {
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    return emailRegex.hasMatch(this);
  }

  /// Telefon numarası formatı kontrolü
  bool get isValidPhone {
    final phoneRegex = RegExp(r'^[0-9]{10,}$');
    return phoneRegex.hasMatch(replaceAll(RegExp(r'[\s\-\(\)]'), ''));
  }

  /// Sayısal değer mi kontrolü
  bool get isNumeric {
    return double.tryParse(this) != null;
  }

  /// Double'a çevir (null-safe)
  double? toDoubleOrNull() => double.tryParse(this);

  /// Int'e çevir (null-safe)
  int? toIntOrNull() => int.tryParse(this);

  /// Double'a çevir (varsayılan değer ile)
  double toDoubleOr(double defaultValue) =>
      double.tryParse(this) ?? defaultValue;

  /// Int'e çevir (varsayılan değer ile)
  int toIntOr(int defaultValue) => int.tryParse(this) ?? defaultValue;

  /// Belirli uzunlukta kısalt
  String truncate(int maxLength, {String suffix = '...'}) {
    if (length <= maxLength) return this;
    return '${substring(0, maxLength - suffix.length)}$suffix';
  }

  /// Boşlukları temizle
  String get trimAll => replaceAll(RegExp(r'\s+'), ' ').trim();

  /// Sadece rakamları al
  String get digitsOnly => replaceAll(RegExp(r'[^0-9]'), '');

  /// Sadece harfleri al
  String get lettersOnly => replaceAll(RegExp(r'[^a-zA-ZğüşıöçĞÜŞİÖÇ]'), '');

  /// Para birimi formatı (örn: "1,234.56")
  String get asCurrency {
    final number = double.tryParse(this);
    if (number == null) return this;
    return number
        .toStringAsFixed(2)
        .replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]},',
        );
  }
}

/// Nullable String için extension
extension NullableStringExtension on String? {
  /// Null veya boş mu kontrolü
  bool get isNullOrEmpty => this == null || this!.isEmpty;

  /// Null veya boş değil mi kontrolü
  bool get isNotNullOrEmpty => this != null && this!.isNotEmpty;

  /// Null ise varsayılan değer döndür
  String orEmpty() => this ?? '';

  /// Null ise varsayılan değer döndür
  String orDefault(String defaultValue) => this ?? defaultValue;
}
