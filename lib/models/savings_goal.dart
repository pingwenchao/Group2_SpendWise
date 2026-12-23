import 'model_parsers.dart';

/// SpendWise Pro savings target model with deadline and progress helpers.
class SavingsGoal {
  final String id;
  final String uid;
  final String title;
  final double targetAmount;
  final double currentAmount;
  final DateTime deadline;
  final int updatedAt;
  final bool isDeleted;

  const SavingsGoal({
    required this.id,
    required this.uid,
    required this.title,
    required this.targetAmount,
    this.currentAmount = 0,
    required this.deadline,
    required this.updatedAt,
    this.isDeleted = false,
  });

  double get progress =>
      targetAmount <= 0 ? 0.0 : (currentAmount / targetAmount).clamp(0.0, 1.0);

  double get remaining =>
      (targetAmount - currentAmount).clamp(0.0, double.infinity);

  bool get isCompleted => targetAmount > 0 && currentAmount >= targetAmount;

  SavingsGoal copyWith({
    String? title,
    double? targetAmount,
    double? currentAmount,
    DateTime? deadline,
    int? updatedAt,
    bool? isDeleted,
  }) {
    return SavingsGoal(
      id: id,
      uid: uid,
      title: title ?? this.title,
      targetAmount: targetAmount ?? this.targetAmount,
      currentAmount: currentAmount ?? this.currentAmount,
      deadline: deadline ?? this.deadline,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'uid': uid,
        'title': title,
        'targetAmount': targetAmount,
        'currentAmount': currentAmount,
        'deadline': deadline.millisecondsSinceEpoch,
        'updatedAt': updatedAt,
        'isDeleted': isDeleted ? 1 : 0,
      };

  Map<String, dynamic> toFirestoreMap() => {
        'id': id,
        'uid': uid,
        'title': title,
        'targetAmount': targetAmount,
        'currentAmount': currentAmount,
        'deadline': deadline.millisecondsSinceEpoch,
        'updatedAt': updatedAt,
        'isDeleted': isDeleted,
      };

  factory SavingsGoal.fromMap(Map<String, dynamic> map) {
    return SavingsGoal(
      id: parseString(map['id']),
      uid: parseString(map['uid']),
      title: parseString(map['title'], fallback: 'Savings Goal'),
      targetAmount: parseDouble(map['targetAmount']),
      currentAmount: parseDouble(map['currentAmount']),
      deadline: DateTime.fromMillisecondsSinceEpoch(
        parseEpochMs(map['deadline']),
      ),
      updatedAt: parseEpochMs(map['updatedAt']),
      isDeleted: parseBool(map['isDeleted']),
    );
  }
}
