/// Form validasyon helper'ları
class Validators {
  Validators._();

  /// Email validasyonu
  static String? email(String? value, {String? message}) {
    if (value == null || value.isEmpty) {
      return message ?? 'Email is required';
    }
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    if (!emailRegex.hasMatch(value)) {
      return message ?? 'Please enter a valid email';
    }
    return null;
  }

  /// Şifre validasyonu
  static String? password(String? value, {int minLength = 6, String? message}) {
    if (value == null || value.isEmpty) {
      return message ?? 'Password is required';
    }
    if (value.length < minLength) {
      return message ?? 'Password must be at least $minLength characters';
    }
    return null;
  }

  /// Zorunlu alan validasyonu
  static String? required(String? value, {String? fieldName, String? message}) {
    if (value == null || value.trim().isEmpty) {
      return message ?? '${fieldName ?? 'This field'} is required';
    }
    return null;
  }

  /// Sayı validasyonu
  static String? number(String? value, {String? message}) {
    if (value == null || value.isEmpty) {
      return message ?? 'Please enter a number';
    }
    if (double.tryParse(value) == null) {
      return message ?? 'Please enter a valid number';
    }
    return null;
  }

  /// Pozitif sayı validasyonu
  static String? positiveNumber(String? value, {String? message}) {
    final numberError = number(value, message: message);
    if (numberError != null) return numberError;

    final num = double.parse(value!);
    if (num <= 0) {
      return message ?? 'Please enter a positive number';
    }
    return null;
  }

  /// Minimum değer validasyonu
  static String? minValue(String? value, double min, {String? message}) {
    final numberError = number(value, message: message);
    if (numberError != null) return numberError;

    final num = double.parse(value!);
    if (num < min) {
      return message ?? 'Value must be at least $min';
    }
    return null;
  }

  /// Maximum değer validasyonu
  static String? maxValue(String? value, double max, {String? message}) {
    final numberError = number(value, message: message);
    if (numberError != null) return numberError;

    final num = double.parse(value!);
    if (num > max) {
      return message ?? 'Value must be at most $max';
    }
    return null;
  }

  /// Minimum uzunluk validasyonu
  static String? minLength(String? value, int length, {String? message}) {
    if (value == null || value.length < length) {
      return message ?? 'Must be at least $length characters';
    }
    return null;
  }

  /// Maximum uzunluk validasyonu
  static String? maxLength(String? value, int length, {String? message}) {
    if (value != null && value.length > length) {
      return message ?? 'Must be at most $length characters';
    }
    return null;
  }

  /// Şifre eşleşme validasyonu
  static String? confirmPassword(
    String? value,
    String? password, {
    String? message,
  }) {
    if (value != password) {
      return message ?? 'Passwords do not match';
    }
    return null;
  }

  /// Telefon numarası validasyonu
  static String? phone(String? value, {String? message}) {
    if (value == null || value.isEmpty) {
      return message ?? 'Phone number is required';
    }
    final cleaned = value.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    if (cleaned.length < 10 || !RegExp(r'^[0-9]+$').hasMatch(cleaned)) {
      return message ?? 'Please enter a valid phone number';
    }
    return null;
  }

  /// Birden fazla validatörü birleştir
  static String? combine(
    String? value,
    List<String? Function(String?)> validators,
  ) {
    for (final validator in validators) {
      final error = validator(value);
      if (error != null) return error;
    }
    return null;
  }
}
