/// Direction of a financial transaction entry.
enum TransactionType {
  expense,
  income;

  String get label => switch (this) {
        TransactionType.expense => 'Expense',
        TransactionType.income => 'Income',
      };

  static TransactionType fromStorage(String? raw) =>
      raw?.toLowerCase() == 'income'
          ? TransactionType.income
          : TransactionType.expense;
}

/// Core income/expense record stored locally in SQLite (primary) and
/// optionally synced to Cloud Firestore for SpendWise Pro users.
///
/// [receiptFile] holds the local filename of the full compressed receipt image
/// saved in the private app directory. [receiptThumbBase64] optionally holds a
/// Spark-plan-friendly `<150 KB` compressed thumbnail when the Pro user enables
/// thumbnail cloud sync (applying the Week 8 `dart:ui` resizing pattern).
class TransactionItem {
  final String id;
  final String uid;
  final TransactionType type;
  final double amount;
  final String categoryId;
  final DateTime date;
  final String note;
  final String? receiptFile;
  final String? receiptThumbBase64;
  final int updatedAt;
  final bool isDeleted;

  const TransactionItem({
    required this.id,
    required this.uid,
    required this.type,
    required this.amount,
    required this.categoryId,
    required this.date,
    this.note = '',
    this.receiptFile,
    this.receiptThumbBase64,
    required this.updatedAt,
    this.isDeleted = false,
  });

  bool get hasReceipt =>
      (receiptFile != null && receiptFile!.trim().isNotEmpty) ||
      (receiptThumbBase64 != null && receiptThumbBase64!.trim().isNotEmpty);

  /// Normalized month key in `YYYY-MM` format for budgets and charts.
  String get monthKey =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}';

  TransactionItem copyWith({
    TransactionType? type,
    double? amount,
    String? categoryId,
    DateTime? date,
    String? note,
    String? receiptFile,
    bool clearReceiptFile = false,
    String? receiptThumbBase64,
    bool clearReceiptThumb = false,
    int? updatedAt,
    bool? isDeleted,
  }) {
    return TransactionItem(
      id: id,
      uid: uid,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      categoryId: categoryId ?? this.categoryId,
      date: date ?? this.date,
      note: note ?? this.note,
      receiptFile: clearReceiptFile ? null : (receiptFile ?? this.receiptFile),
      receiptThumbBase64: clearReceiptThumb
          ? null
          : (receiptThumbBase64 ?? this.receiptThumbBase64),
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'uid': uid,
        'type': type.name,
        'amount': amount,
        'categoryId': categoryId,
        'date': date.millisecondsSinceEpoch,
        'note': note,
        'receiptFile': receiptFile,
        'receiptThumbBase64': receiptThumbBase64,
        'updatedAt': updatedAt,
        'isDeleted': isDeleted ? 1 : 0,
      };

  Map<String, dynamic> toFirestoreMap({required bool includeThumbnail}) => {
        'id': id,
        'uid': uid,
        'type': type.name,
        'amount': amount,
        'categoryId': categoryId,
        'date': date.millisecondsSinceEpoch,
        'note': note,
        'receiptFile': receiptFile,
        'receiptThumbBase64': includeThumbnail ? receiptThumbBase64 : null,
        'updatedAt': updatedAt,
        'isDeleted': isDeleted,
      };

  factory TransactionItem.fromMap(Map<String, dynamic> map) {
    final rawDeleted = map['isDeleted'];
    return TransactionItem(
      id: map['id'] as String,
      uid: map['uid'] as String,
      type: TransactionType.fromStorage(map['type'] as String?),
      amount: (map['amount'] as num).toDouble(),
      categoryId: map['categoryId'] as String,
      date: DateTime.fromMillisecondsSinceEpoch((map['date'] as num).toInt()),
      note: (map['note'] as String?) ?? '',
      receiptFile: map['receiptFile'] as String?,
      receiptThumbBase64: map['receiptThumbBase64'] as String?,
      updatedAt: (map['updatedAt'] as num?)?.toInt() ?? 0,
      isDeleted: rawDeleted == true || rawDeleted == 1,
    );
  }
}
