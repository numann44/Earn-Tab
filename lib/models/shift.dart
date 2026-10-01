import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class Shift {
  final String id;
  final DateTime date;
  final String startTime;
  final String endTime;
  final double workingHours;
  final double hourlyRate;
  final double tips;
  final bool isConfirmed;
  final String notes;
  final bool isPlannedShift;
  final String? plannedStartTime;
  final String? plannedEndTime;
  final String? jobId;
  final String? jobTitle;

  Shift({
    required this.id,
    required this.date,
    this.startTime = '09:00',
    this.endTime = '17:00',
    required this.workingHours,
    required this.hourlyRate,
    this.tips = 0,
    this.isConfirmed = false,
    this.notes = '',
    this.isPlannedShift = false,
    this.plannedStartTime,
    this.plannedEndTime,
    this.jobId,
    this.jobTitle,
  });

  double get totalEarnings =>
      isPlannedShift ? 0.0 : (workingHours * hourlyRate) + tips;
  double get estimatedEarnings => totalEarnings; // Alias for compatibility
  double get salary => isPlannedShift ? 0.0 : workingHours * hourlyRate;

  // Calculate planned hours based on time range
  double get plannedHours {
    if (!isPlannedShift || plannedStartTime == null || plannedEndTime == null) {
      return 0.0;
    }

    try {
      final startParts = plannedStartTime!.split(':');
      final endParts = plannedEndTime!.split(':');

      final startMinutes =
          int.parse(startParts[0]) * 60 + int.parse(startParts[1]);
      final endMinutes = int.parse(endParts[0]) * 60 + int.parse(endParts[1]);

      final diffMinutes = endMinutes - startMinutes;
      return diffMinutes / 60.0;
    } catch (e) {
      return 0.0;
    }
  }

  // Get display hours (actual hours for confirmed shifts, planned hours for planned shifts)
  double get displayHours => isPlannedShift ? plannedHours : workingHours;

  // Get time range display
  String get timeRangeDisplay {
    if (isPlannedShift && plannedStartTime != null && plannedEndTime != null) {
      return '$plannedStartTime - $plannedEndTime';
    }
    return '$startTime - $endTime';
  }

  bool get isToday {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  bool get isPast {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final shiftDate = DateTime(date.year, date.month, date.day);
    return shiftDate.isBefore(today);
  }

  bool get isFuture {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final shiftDate = DateTime(date.year, date.month, date.day);
    return shiftDate.isAfter(today);
  }

  bool get isActive => isToday;
  bool get isPlanned => isFuture;

  String get status {
    if (isPlannedShift) return 'Planned Shift';
    if (isToday) return 'Active';
    if (isFuture) return 'Planned';
    return 'Confirmed';
  }

  String get dayName {
    return DateFormat('EEEE').format(date);
  }

  String get formattedDate {
    return DateFormat('d MMMM yyyy').format(date);
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'startTime': startTime,
      'endTime': endTime,
      'workingHours': workingHours,
      'hourlyRate': hourlyRate,
      'tips': tips,
      'isConfirmed': isConfirmed,
      'notes': notes,
      'isPlannedShift': isPlannedShift,
      'plannedStartTime': plannedStartTime,
      'plannedEndTime': plannedEndTime,
      'jobId': jobId,
      'jobTitle': jobTitle,
    };
  }

  factory Shift.fromJson(Map<String, dynamic> json) {
    return Shift(
      id: json['id'] ?? '',
      date: DateTime.parse(json['date']),
      startTime: json['startTime'] ?? '09:00',
      endTime: json['endTime'] ?? '17:00',
      workingHours: (json['workingHours'] ?? 0).toDouble(),
      hourlyRate: (json['hourlyRate'] ?? 0).toDouble(),
      tips: (json['tips'] ?? 0).toDouble(),
      isConfirmed: json['isConfirmed'] ?? false,
      notes: json['notes'] ?? '',
      isPlannedShift: json['isPlannedShift'] ?? false,
      plannedStartTime: json['plannedStartTime'],
      plannedEndTime: json['plannedEndTime'],
      jobId: json['jobId'],
      jobTitle: json['jobTitle'],
    );
  }

  factory Shift.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Shift.fromJson({...data, 'id': doc.id});
  }

  Shift copyWith({
    String? id,
    DateTime? date,
    String? startTime,
    String? endTime,
    double? workingHours,
    double? hourlyRate,
    double? tips,
    bool? isConfirmed,
    String? notes,
    bool? isPlannedShift,
    String? plannedStartTime,
    String? plannedEndTime,
    String? jobId,
    String? jobTitle,
  }) {
    return Shift(
      id: id ?? this.id,
      date: date ?? this.date,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      workingHours: workingHours ?? this.workingHours,
      hourlyRate: hourlyRate ?? this.hourlyRate,
      tips: tips ?? this.tips,
      isConfirmed: isConfirmed ?? this.isConfirmed,
      notes: notes ?? this.notes,
      isPlannedShift: isPlannedShift ?? this.isPlannedShift,
      plannedStartTime: plannedStartTime ?? this.plannedStartTime,
      plannedEndTime: plannedEndTime ?? this.plannedEndTime,
      jobId: jobId ?? this.jobId,
      jobTitle: jobTitle ?? this.jobTitle,
    );
  }
}
