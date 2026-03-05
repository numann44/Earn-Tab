import 'package:cloud_firestore/cloud_firestore.dart';

class EarningGoal {
  final String id;
  final double targetAmount;
  final DateTime createdDate;
  final DateTime targetDate; // Required target date

  EarningGoal({
    required this.id,
    required this.targetAmount,
    required this.createdDate,
    required this.targetDate,
  });

  factory EarningGoal.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return EarningGoal(
      id: doc.id,
      targetAmount: (data['targetAmount'] ?? 0.0).toDouble(),
      createdDate: (data['createdDate'] as Timestamp).toDate(),
      targetDate: (data['targetDate'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'targetAmount': targetAmount,
      'createdDate': Timestamp.fromDate(createdDate),
      'targetDate': Timestamp.fromDate(targetDate),
    };
  }

  EarningGoal copyWith({
    String? id,
    double? targetAmount,
    DateTime? createdDate,
    DateTime? targetDate,
  }) {
    return EarningGoal(
      id: id ?? this.id,
      targetAmount: targetAmount ?? this.targetAmount,
      createdDate: createdDate ?? this.createdDate,
      targetDate: targetDate ?? this.targetDate,
    );
  }
}
