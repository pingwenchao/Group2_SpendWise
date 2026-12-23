import 'currency_config.dart';
import 'model_parsers.dart';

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
/// [amount] is always stored in the user's base currency. When the transaction
/// was logged in a foreign currency, [originalAmount] and [originalCurrency]
/// preserve the exact original entry value.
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
  final double? originalAmount;
  final String? originalCurrency;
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
    this.originalAmount,
    this.originalCurrency,
    required this.updatedAt,
    this.isDeleted = false,
  });

  bool get hasReceipt =>
      (receiptFile != null && receiptFile!.trim().isNotEmpty) ||
      (receiptThumbBase64 != null && receiptThumbBase64!.trim().isNotEmpty);

  bool get hasOriginalCurrency =>
      originalAmount != null &&
      originalAmount!.isFinite &&
      originalAmount! > 0 &&
      originalCurrency != null &&
      originalCurrency!.trim().isNotEmpty;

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
    double? originalAmount,
    bool clearOriginalAmount = false,
    String? originalCurrency,
    bool clearOriginalCurrency = false,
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
      originalAmount:
          clearOriginalAmount ? null : (originalAmount ?? this.originalAmount),
      originalCurrency: clearOriginalCurrency
          ? null
          : (originalCurrency ?? this.originalCurrency),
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
        'originalAmount': hasOriginalCurrency ? originalAmount : null,
        'originalCurrency': hasOriginalCurrency
            ? CurrencyCatalog.normalizeCode(originalCurrency)
            : null,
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
        'originalAmount': hasOriginalCurrency ? originalAmount : null,
        'originalCurrency': hasOriginalCurrency
            ? CurrencyCatalog.normalizeCode(originalCurrency)
            : null,
        'updatedAt': updatedAt,
        'isDeleted': isDeleted,
      };

  factory TransactionItem.fromMap(Map<String, dynamic> map) {
    final rawDate = map['date'];
    final rawOrigAmount = map['originalAmount'];
    final double? parsedOrigAmount =
        rawOrigAmount == null ? null : parseDouble(rawOrigAmount);
    final rawOrigCurrency = parseNullableString(map['originalCurrency']);
    final validOrig = parsedOrigAmount != null &&
        parsedOrigAmount.isFinite &&
        parsedOrigAmount > 0 &&
        rawOrigCurrency != null &&
        rawOrigCurrency.trim().isNotEmpty;

    return TransactionItem(
      id: parseString(map['id']),
      uid: parseString(map['uid']),
      type: TransactionType.fromStorage(parseNullableString(map['type'])),
      amount: parseDouble(map['amount']),
      categoryId: parseString(map['categoryId']),
      date: DateTime.fromMillisecondsSinceEpoch(parseEpochMs(rawDate)),
      note: parseString(map['note']),
      receiptFile: parseNullableString(map['receiptFile']),
      receiptThumbBase64: parseNullableString(map['receiptThumbBase64']),
      originalAmount: validOrig ? parsedOrigAmount : null,
      originalCurrency:
          validOrig ? CurrencyCatalog.normalizeCode(rawOrigCurrency) : null,
      updatedAt: parseEpochMs(map['updatedAt']),
      isDeleted: parseBool(map['isDeleted']),
    );
  }
}
