/// Monthly spending limit record.
/// When [categoryId] is `null`, the budget represents the overall monthly limit.
class BudgetItem {
  final String id;
  final String uid;
  final String? categoryId;
  final String month; // Format: YYYY-MM
  final double limitAmount;
  final int updatedAt;
  final bool isDeleted;

  const BudgetItem({
    required this.id,
    required this.uid,
    this.categoryId,
    required this.month,
    required this.limitAmount,
    required this.updatedAt,
    this.isDeleted = false,
  });

  bool get isOverall => categoryId == null || categoryId!.isEmpty;

  BudgetItem copyWith({
    String? categoryId,
    bool clearCategoryId = false,
    String? month,
    double? limitAmount,
    int? updatedAt,
    bool? isDeleted,
  }) {
    return BudgetItem(
      id: id,
      uid: uid,
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      month: month ?? this.month,
      limitAmount: limitAmount ?? this.limitAmount,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'uid': uid,
        'categoryId': categoryId,
        'month': month,
        'limitAmount': limitAmount,
        'updatedAt': updatedAt,
        'isDeleted': isDeleted ? 1 : 0,
      };

  Map<String, dynamic> toFirestoreMap() => {
        'id': id,
        'uid': uid,
        'categoryId': categoryId,
        'month': month,
        'limitAmount': limitAmount,
        'updatedAt': updatedAt,
        'isDeleted': isDeleted,
      };

  factory BudgetItem.fromMap(Map<String, dynamic> map) {
    final rawDeleted = map['isDeleted'];
    return BudgetItem(
      id: map['id'] as String,
      uid: map['uid'] as String,
      categoryId: map['categoryId'] as String?,
      month: map['month'] as String,
      limitAmount: (map['limitAmount'] as num).toDouble(),
      updatedAt: (map['updatedAt'] as num?)?.toInt() ?? 0,
      isDeleted: rawDeleted == true || rawDeleted == 1,
    );
  }
}
