import 'dart:math' as math;

/// double için extension metodları
extension DoubleExtension on double {
  /// Para birimi formatı (örn: "$1,234.56")
  String toCurrency({String symbol = '\$', int decimals = 2}) {
    final formatted = toStringAsFixed(decimals).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
    return '$symbol$formatted';
  }

  /// Yüzde formatı (örn: "45.5%")
  String toPercentage({int decimals = 1}) {
    return '${toStringAsFixed(decimals)}%';
  }

  /// Saat formatı (örn: 2.5 -> "2h 30m")
  String toHoursMinutes() {
    final hours = floor();
    final minutes = ((this - hours) * 60).round();
    if (hours > 0 && minutes > 0) {
      return '${hours}h ${minutes}m';
    } else if (hours > 0) {
      return '${hours}h';
    } else {
      return '${minutes}m';
    }
  }

  /// Belirli aralıkta sınırla
  double clampTo(double min, double max) => clamp(min, max).toDouble();

  /// Yuvarlama
  double roundToDecimal(int decimals) {
    if (decimals < 0) throw RangeError.value(decimals, 'decimals');
    final mod = math.pow(10, decimals).toDouble();
    return (this * mod).round() / mod;
  }
}

/// int için extension metodları
extension IntExtension on int {
  /// Ordinal format (1st, 2nd, 3rd...)
  String get ordinal {
    if (this >= 11 && this <= 13) {
      return '${this}th';
    }
    switch (this % 10) {
      case 1:
        return '${this}st';
      case 2:
        return '${this}nd';
      case 3:
        return '${this}rd';
      default:
        return '${this}th';
    }
  }

  /// Türkçe ordinal (1., 2., 3....)
  String get ordinalTr => '$this.';

  /// Belirli basamak sayısına tamamla (örn: 5.padLeft(3) -> "005")
  String padWithZeros(int width) => toString().padLeft(width, '0');
}
