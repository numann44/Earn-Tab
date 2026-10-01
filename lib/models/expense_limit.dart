class ExpenseLimit {
  final String id;
  final String category;
  final double limitAmount;
  final String period; // 'daily', 'weekly', 'monthly'
  final DateTime createdAt;

  ExpenseLimit({
    required this.id,
    required this.category,
    required this.limitAmount,
    required this.period,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'category': category,
      'limitAmount': limitAmount,
      'period': period,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory ExpenseLimit.fromJson(Map<String, dynamic> json) {
    return ExpenseLimit(
      id: json['id'] ?? '',
      category: json['category'] ?? '',
      limitAmount: (json['limitAmount'] ?? 0).toDouble(),
      period: json['period'] ?? 'monthly',
      createdAt: DateTime.parse(
        json['createdAt'] ?? DateTime.now().toIso8601String(),
      ),
    );
  }
}
