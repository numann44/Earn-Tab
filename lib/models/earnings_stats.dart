/// Aylık kazanç istatistikleri modeli
///
/// Bu model, kullanıcıların eyalet/şehir bazlı aylık kazançlarını
/// saklamak için kullanılır. Admin panel/web sitesi için veri sağlar.
class EarningsStats {
  final String id;
  final String userId;
  final String state;
  final String city;
  final String? jobId;
  final String? jobTitle;
  final String month; // "2026-02" formatında
  final int year;
  final int monthNumber;
  final double totalEarnings;
  final double totalHours;
  final int shiftCount;
  final double averageHourlyRate;
  final DateTime updatedAt;

  EarningsStats({
    required this.id,
    required this.userId,
    required this.state,
    required this.city,
    this.jobId,
    this.jobTitle,
    required this.month,
    required this.year,
    required this.monthNumber,
    required this.totalEarnings,
    required this.totalHours,
    required this.shiftCount,
    required this.averageHourlyRate,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'state': state,
      'city': city,
      'jobId': jobId,
      'jobTitle': jobTitle,
      'month': month,
      'year': year,
      'monthNumber': monthNumber,
      'totalEarnings': totalEarnings,
      'totalHours': totalHours,
      'shiftCount': shiftCount,
      'averageHourlyRate': averageHourlyRate,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory EarningsStats.fromJson(Map<String, dynamic> json) {
    return EarningsStats(
      id: json['id'] ?? '',
      userId: json['userId'] ?? '',
      state: json['state'] ?? '',
      city: json['city'] ?? '',
      jobId: json['jobId'],
      jobTitle: json['jobTitle'],
      month: json['month'] ?? '',
      year: json['year'] ?? 0,
      monthNumber: json['monthNumber'] ?? 0,
      totalEarnings: (json['totalEarnings'] ?? 0).toDouble(),
      totalHours: (json['totalHours'] ?? 0).toDouble(),
      shiftCount: json['shiftCount'] ?? 0,
      averageHourlyRate: (json['averageHourlyRate'] ?? 0).toDouble(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'])
          : DateTime.now(),
    );
  }

  /// Yeni bir istatistik oluştur (ilk kez)
  factory EarningsStats.create({
    required String userId,
    required String state,
    required String city,
    String? jobId,
    String? jobTitle,
    required DateTime forMonth,
    required double totalEarnings,
    required double totalHours,
    required int shiftCount,
  }) {
    final monthStr =
        '${forMonth.year}-${forMonth.month.toString().padLeft(2, '0')}';
    final avgRate = totalHours > 0 ? totalEarnings / totalHours : 0.0;
    final docId = jobId != null
        ? '${userId}_${jobId}_$monthStr'
        : '${userId}_$monthStr';

    return EarningsStats(
      id: docId,
      userId: userId,
      state: state,
      city: city,
      jobId: jobId,
      jobTitle: jobTitle,
      month: monthStr,
      year: forMonth.year,
      monthNumber: forMonth.month,
      totalEarnings: totalEarnings,
      totalHours: totalHours,
      shiftCount: shiftCount,
      averageHourlyRate: avgRate,
      updatedAt: DateTime.now(),
    );
  }

  EarningsStats copyWith({
    String? id,
    String? userId,
    String? state,
    String? city,
    String? jobId,
    String? jobTitle,
    String? month,
    int? year,
    int? monthNumber,
    double? totalEarnings,
    double? totalHours,
    int? shiftCount,
    double? averageHourlyRate,
    DateTime? updatedAt,
  }) {
    return EarningsStats(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      state: state ?? this.state,
      city: city ?? this.city,
      jobId: jobId ?? this.jobId,
      jobTitle: jobTitle ?? this.jobTitle,
      month: month ?? this.month,
      year: year ?? this.year,
      monthNumber: monthNumber ?? this.monthNumber,
      totalEarnings: totalEarnings ?? this.totalEarnings,
      totalHours: totalHours ?? this.totalHours,
      shiftCount: shiftCount ?? this.shiftCount,
      averageHourlyRate: averageHourlyRate ?? this.averageHourlyRate,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
