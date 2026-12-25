import 'model_parsers.dart';
import 'transaction_item.dart';

/// Recurrence interval for scheduled bills, subscriptions, or allowances.
enum RecurringFrequency {
  weekly,
  monthly;

  String get label => switch (this) {
        RecurringFrequency.weekly => 'Weekly',
        RecurringFrequency.monthly => 'Monthly',
      };

  static RecurringFrequency fromStorage(String? raw) =>
      raw?.toLowerCase() == 'weekly'
          ? RecurringFrequency.weekly
          : RecurringFrequency.monthly;

  /// Advances [from] by one cycle. For monthly rules, clamps the day to the
  /// target month's last valid day (e.g., Jan 31 -> Feb 28 / Feb 29).
  DateTime nextDueDateAfter(DateTime from) {
    final normalized = DateTime(from.year, from.month, from.day, 12, 0);
    if (this == RecurringFrequency.weekly) {
      return normalized.add(const Duration(days: 7));
    }
    final nextYear = normalized.month == 12 ? normalized.year + 1 : normalized.year;
    final nextMonth = normalized.month == 12 ? 1 : normalized.month + 1;
    final lastDay = DateTime(nextYear, nextMonth + 1, 0).day;
    final clampedDay = normalized.day.clamp(1, lastDay);
    return DateTime(nextYear, nextMonth, clampedDay, 12, 0);
  }
}

/// Persisted recurring bill, subscription, or allowance rule synced between
/// SQLite (`recurring_rules`) and Cloud Firestore (`users/{uid}/recurring_rules`).
class RecurringRule {
  final String id;
  final String uid;
  final String title;
  final double amount;
  final String categoryId;
  final TransactionType type;
  final RecurringFrequency frequency;
  final DateTime nextDueDate;
  final bool isActive;
  final int updatedAt;
  final bool isDeleted;

  const RecurringRule({
    required this.id,
    required this.uid,
    required this.title,
    required this.amount,
    required this.categoryId,
    this.type = TransactionType.expense,
    this.frequency = RecurringFrequency.monthly,
    required this.nextDueDate,
    this.isActive = true,
    required this.updatedAt,
    this.isDeleted = false,
  });

  /// Calendar-day delta between [now] and [nextDueDate] (negative = overdue).
  int daysUntilDue(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(nextDueDate.year, nextDueDate.month, nextDueDate.day);
    return due.difference(today).inDays;
  }

  bool isDueWithinDays(DateTime now, {int days = 7}) =>
      isActive && !isDeleted && daysUntilDue(now) <= days;

  RecurringRule copyWith({
    String? title,
    double? amount,
    String? categoryId,
    TransactionType? type,
    RecurringFrequency? frequency,
    DateTime? nextDueDate,
    bool? isActive,
    int? updatedAt,
    bool? isDeleted,
  }) {
    return RecurringRule(
      id: id,
      uid: uid,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      categoryId: categoryId ?? this.categoryId,
      type: type ?? this.type,
      frequency: frequency ?? this.frequency,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      isActive: isActive ?? this.isActive,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'uid': uid,
        'title': title,
        'amount': amount,
        'categoryId': categoryId,
        'type': type.name,
        'frequency': frequency.name,
        'nextDueDate': nextDueDate.millisecondsSinceEpoch,
        'isActive': isActive ? 1 : 0,
        'updatedAt': updatedAt,
        'isDeleted': isDeleted ? 1 : 0,
      };

  Map<String, dynamic> toFirestoreMap() => {
        'id': id,
        'uid': uid,
        'title': title,
        'amount': amount,
        'categoryId': categoryId,
        'type': type.name,
        'frequency': frequency.name,
        'nextDueDate': nextDueDate.millisecondsSinceEpoch,
        'isActive': isActive,
        'updatedAt': updatedAt,
        'isDeleted': isDeleted,
      };

  factory RecurringRule.fromMap(Map<String, dynamic> map) {
    final rawTitle = parseString(map['title']).trim();
    final rawDueMs = parseEpochMs(map['nextDueDate']);
    return RecurringRule(
      id: parseString(map['id']),
      uid: parseString(map['uid']),
      title: rawTitle.isNotEmpty ? rawTitle : 'Recurring Bill',
      amount: parseDouble(map['amount']),
      categoryId: parseString(map['categoryId']),
      type: TransactionType.fromStorage(parseNullableString(map['type'])),
      frequency:
          RecurringFrequency.fromStorage(parseNullableString(map['frequency'])),
      nextDueDate: DateTime.fromMillisecondsSinceEpoch(
        rawDueMs > 0 ? rawDueMs : DateTime.now().millisecondsSinceEpoch,
      ),
      isActive: map['isActive'] == null ? true : parseBool(map['isActive']),
      updatedAt: parseEpochMs(map['updatedAt']),
      isDeleted: parseBool(map['isDeleted']),
    );
  }
}
