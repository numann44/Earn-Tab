import 'package:intl/intl.dart';

/// DateTime için extension metodları
extension DateTimeExtension on DateTime {
  /// Bugün mü kontrolü
  bool get isToday {
    final now = DateTime.now();
    return year == now.year && month == now.month && day == now.day;
  }

  /// Dün mü kontrolü
  bool get isYesterday {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    return year == yesterday.year &&
        month == yesterday.month &&
        day == yesterday.day;
  }

  /// Yarın mı kontrolü
  bool get isTomorrow {
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    return year == tomorrow.year &&
        month == tomorrow.month &&
        day == tomorrow.day;
  }

  /// Gelecekte mi kontrolü
  bool get isFutureDate {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final thisDate = DateTime(year, month, day);
    return thisDate.isAfter(today);
  }

  /// Geçmişte mi kontrolü
  bool get isPastDate {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final thisDate = DateTime(year, month, day);
    return thisDate.isBefore(today);
  }

  /// Bu hafta içinde mi kontrolü
  bool get isThisWeek {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final endOfWeek = startOfWeek.add(const Duration(days: 6));
    final thisDate = DateTime(year, month, day);
    return thisDate.isAfter(startOfWeek.subtract(const Duration(days: 1))) &&
        thisDate.isBefore(endOfWeek.add(const Duration(days: 1)));
  }

  /// Bu ay içinde mi kontrolü
  bool get isThisMonth {
    final now = DateTime.now();
    return year == now.year && month == now.month;
  }

  /// Aynı gün mü kontrolü
  bool isSameDay(DateTime other) {
    return year == other.year && month == other.month && day == other.day;
  }

  /// Haftanın başlangıcı (Pazartesi)
  DateTime get startOfWeek {
    return subtract(Duration(days: weekday - 1));
  }

  /// Haftanın sonu (Pazar)
  DateTime get endOfWeek {
    return startOfWeek.add(const Duration(days: 6));
  }

  /// Ayın başlangıcı
  DateTime get startOfMonth {
    return DateTime(year, month, 1);
  }

  /// Ayın sonu
  DateTime get endOfMonth {
    return DateTime(year, month + 1, 0);
  }

  /// Günün başlangıcı
  DateTime get startOfDay {
    return DateTime(year, month, day);
  }

  /// Günün sonu
  DateTime get endOfDay {
    return DateTime(year, month, day, 23, 59, 59, 999);
  }

  // ===== Formatlama =====

  /// Uzun tarih formatı (örn: "15 Ocak 2024")
  String get formattedLong => DateFormat('d MMMM yyyy').format(this);

  /// Kısa tarih formatı (örn: "15/01/2024")
  String get formattedShort => DateFormat('dd/MM/yyyy').format(this);

  /// Sadece gün adı (örn: "Pazartesi")
  String get dayName => DateFormat('EEEE').format(this);

  /// Kısa gün adı (örn: "Pzt")
  String get dayNameShort => DateFormat('E').format(this);

  /// Ay adı (örn: "Ocak")
  String get monthName => DateFormat('MMMM').format(this);

  /// Kısa ay adı (örn: "Oca")
  String get monthNameShort => DateFormat('MMM').format(this);

  /// Saat formatı (örn: "14:30")
  String get timeFormatted => DateFormat('HH:mm').format(this);

  /// Tarih ve saat formatı
  String get dateTimeFormatted => DateFormat('dd/MM/yyyy HH:mm').format(this);

  /// ISO 8601 formatı
  String get isoFormatted => toIso8601String();

  /// Göreceli zaman (örn: "2 gün önce")
  String get timeAgo {
    final now = DateTime.now();
    final difference = now.difference(this);

    if (difference.inDays > 365) {
      final years = (difference.inDays / 365).floor();
      return '$years yıl önce';
    } else if (difference.inDays > 30) {
      final months = (difference.inDays / 30).floor();
      return '$months ay önce';
    } else if (difference.inDays > 0) {
      return '${difference.inDays} gün önce';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} saat önce';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} dakika önce';
    } else {
      return 'Az önce';
    }
  }

  /// Belirli bir locale ile formatla
  String format(String pattern, {String? locale}) {
    return DateFormat(pattern, locale).format(this);
  }
}
