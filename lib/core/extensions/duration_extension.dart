/// Duration için extension metodları
extension DurationExtension on Duration {
  /// Saat:Dakika:Saniye formatında string (örn: "02:30:45")
  String get formatted {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    return '${twoDigits(inHours)}:${twoDigits(inMinutes.remainder(60))}:${twoDigits(inSeconds.remainder(60))}';
  }

  /// Kısa format - Saat:Dakika (örn: "02:30")
  String get formattedShort {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    return '${twoDigits(inHours)}:${twoDigits(inMinutes.remainder(60))}';
  }

  /// Sadece dakika ve saniye (örn: "30:45")
  String get formattedMinutesSeconds {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    return '${twoDigits(inMinutes)}:${twoDigits(inSeconds.remainder(60))}';
  }

  /// Okunabilir format (örn: "2 saat 30 dakika")
  String get readable {
    if (inHours > 0) {
      final minutes = inMinutes.remainder(60);
      if (minutes > 0) {
        return '$inHours saat $minutes dakika';
      }
      return '$inHours saat';
    } else if (inMinutes > 0) {
      final seconds = inSeconds.remainder(60);
      if (seconds > 0) {
        return '$inMinutes dakika $seconds saniye';
      }
      return '$inMinutes dakika';
    } else {
      return '$inSeconds saniye';
    }
  }

  /// İngilizce okunabilir format
  String get readableEn {
    if (inHours > 0) {
      final minutes = inMinutes.remainder(60);
      if (minutes > 0) {
        return '$inHours hour${inHours > 1 ? 's' : ''} $minutes minute${minutes > 1 ? 's' : ''}';
      }
      return '$inHours hour${inHours > 1 ? 's' : ''}';
    } else if (inMinutes > 0) {
      final seconds = inSeconds.remainder(60);
      if (seconds > 0) {
        return '$inMinutes minute${inMinutes > 1 ? 's' : ''} $seconds second${seconds > 1 ? 's' : ''}';
      }
      return '$inMinutes minute${inMinutes > 1 ? 's' : ''}';
    } else {
      return '$inSeconds second${inSeconds > 1 ? 's' : ''}';
    }
  }

  /// Saat olarak decimal değer (örn: 2.5 saat)
  double get inHoursDecimal => inMinutes / 60.0;

  /// Dakika olarak decimal değer
  double get inMinutesDecimal => inSeconds / 60.0;
}
