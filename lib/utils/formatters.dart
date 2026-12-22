import 'package:intl/intl.dart';

import '../models/transaction_item.dart';

/// Shared currency, date, month, and file-size formatting helpers for SpendWise.
class SpendWiseFormatters {
  SpendWiseFormatters._();

  static final NumberFormat _myrNumber = NumberFormat('#,##0.00', 'en_US');
  static final DateFormat _monthLabelFormat = DateFormat('MMMM yyyy', 'en_US');
  static final DateFormat _shortMonthFormat = DateFormat('MMM', 'en_US');
  static final DateFormat _shortDateFormat = DateFormat('d MMM yyyy', 'en_US');

  /// Formats a numeric amount in Malaysian Ringgit, e.g. `RM 1,245.50`.
  static String formatMyr(double amount) {
    final normalized = amount.abs() < 0.005 ? 0.0 : amount;
    final prefix = normalized < 0 ? '-RM ' : 'RM ';
    return '$prefix${_myrNumber.format(normalized.abs())}';
  }

  /// Formats a transaction amount with its semantic sign, e.g. `+RM 50.00` or `-RM 12.50`.
  static String formatSignedMyr(double amount, TransactionType type) {
    final absVal = amount.abs() < 0.005 ? 0.0 : amount.abs();
    final sign = type == TransactionType.income ? '+' : '-';
    return '${sign}RM ${_myrNumber.format(absVal)}';
  }

  /// Formats a net balance difference with an explicit `+` / `-` sign when non-zero.
  static String formatSignedNetMyr(double amount) {
    if (amount.abs() < 0.005) return 'RM 0.00';
    final sign = amount > 0 ? '+' : '-';
    return '${sign}RM ${_myrNumber.format(amount.abs())}';
  }

  /// Normalizes a [DateTime] into a `YYYY-MM` month key, e.g. `2026-12`.
  static String formatMonthKey(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$year-$month';
  }

  /// Parses a `YYYY-MM` key into a `DateTime(year, month, 1)` or returns null.
  static DateTime? parseMonthKey(String monthKey) {
    final parts = monthKey.split('-');
    if (parts.length != 2) return null;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    if (year == null || month == null || month < 1 || month > 12) return null;
    return DateTime(year, month, 1);
  }

  /// Formats a `YYYY-MM` key into a readable month heading, e.g. `December 2026`.
  static String formatMonthLabel(String monthKey) {
    final parsed = parseMonthKey(monthKey);
    if (parsed == null) return monthKey;
    return _monthLabelFormat.format(parsed);
  }

  /// Formats a `YYYY-MM` key into a 3-letter month abbreviation, e.g. `Dec`.
  static String formatShortMonthLabel(String monthKey) {
    final parsed = parseMonthKey(monthKey);
    if (parsed == null) return monthKey;
    return _shortMonthFormat.format(parsed);
  }

  /// Formats a date into `22 Dec 2026`.
  static String formatShortDate(DateTime date) => _shortDateFormat.format(date);

  /// Formats a day section header as `Today`, `Yesterday`, or `20 Dec 2026`.
  static String formatDayGroupHeader(DateTime date, {DateTime? now}) {
    final ref = now ?? DateTime.now();
    final targetDay = DateTime(date.year, date.month, date.day);
    final today = DateTime(ref.year, ref.month, ref.day);
    final yesterday = DateTime(ref.year, ref.month, ref.day - 1);

    if (targetDay == today) return 'Today';
    if (targetDay == yesterday) return 'Yesterday';
    return formatShortDate(date);
  }

  /// Formats byte counts cleanly, e.g. `138 KB` or `1.2 MB`.
  static String formatFileSize(int bytes) {
    if (bytes <= 0) return '0 KB';
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    final kb = (bytes / 1024).ceil();
    return '$kb KB';
  }
}
