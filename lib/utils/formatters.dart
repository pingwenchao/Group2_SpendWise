import 'package:intl/intl.dart';

import '../models/currency_config.dart';
import '../models/transaction_item.dart';

/// Shared currency, date, month, and file-size formatting helpers for SpendWise.
class SpendWiseFormatters {
  SpendWiseFormatters._();

  /// Active base currency code updated by `SettingsViewModel` so existing
  /// formatters render the user's chosen currency consistently across screens.
  static String activeCurrencyCode = CurrencyCatalog.defaultCode;

  static final NumberFormat _twoDecNumber = NumberFormat('#,##0.00', 'en_US');
  static final NumberFormat _zeroDecNumber = NumberFormat('#,##0', 'en_US');
  static final DateFormat _monthLabelFormat = DateFormat('MMMM yyyy', 'en_US');
  static final DateFormat _shortMonthFormat = DateFormat('MMM', 'en_US');
  static final DateFormat _shortDateFormat = DateFormat('d MMM yyyy', 'en_US');

  static String _formatAmountNumber(double absVal, CurrencyConfig config) =>
      config.decimals == 0
          ? _zeroDecNumber.format(absVal.round())
          : _twoDecNumber.format(absVal);

  /// Currency input prefix for the given [currencyCode] (or [activeCurrencyCode]).
  static String currencyPrefix({String? currencyCode}) =>
      CurrencyCatalog.byCode(currencyCode ?? activeCurrencyCode).prefix;

  /// Formats a numeric amount in the given [currencyCode] (defaults to
  /// [activeCurrencyCode]), e.g. `RM 1,245.50`, `¥1,245.50`, `¥1,200`.
  static String formatMoney(double amount, {String? currencyCode}) {
    final config = CurrencyCatalog.byCode(currencyCode ?? activeCurrencyCode);
    final epsilon = config.decimals == 0 ? 0.5 : 0.005;
    final normalized = amount.abs() < epsilon ? 0.0 : amount;
    final sign = normalized < 0 ? '-' : '';
    return '$sign${config.prefix}${_formatAmountNumber(normalized.abs(), config)}';
  }

  /// Formats an ASCII-safe monetary string for PDF Helvetica rendering,
  /// e.g. `MYR 12.50`, `CNY 120.00`, `JPY 1200`.
  static String formatAsciiMoney(double amount, {String? currencyCode}) {
    final config = CurrencyCatalog.byCode(currencyCode ?? activeCurrencyCode);
    final epsilon = config.decimals == 0 ? 0.5 : 0.005;
    final normalized = amount.abs() < epsilon ? 0.0 : amount;
    final sign = normalized < 0 ? '-' : '';
    final formatted = config.decimals == 0
        ? normalized.abs().round().toString()
        : normalized.abs().toStringAsFixed(config.decimals);
    return '$sign${config.code} $formatted';
  }

  /// Formats a transaction amount with its semantic sign, e.g. `+RM 50.00` or `-¥12.50`.
  static String formatSignedMoney(
    double amount,
    TransactionType type, {
    String? currencyCode,
  }) {
    final config = CurrencyCatalog.byCode(currencyCode ?? activeCurrencyCode);
    final epsilon = config.decimals == 0 ? 0.5 : 0.005;
    final absVal = amount.abs() < epsilon ? 0.0 : amount.abs();
    final sign = type == TransactionType.income ? '+' : '-';
    return '$sign${config.prefix}${_formatAmountNumber(absVal, config)}';
  }

  /// Formats a net balance difference with an explicit `+` / `-` sign when non-zero.
  static String formatSignedNetMoney(double amount, {String? currencyCode}) {
    final config = CurrencyCatalog.byCode(currencyCode ?? activeCurrencyCode);
    final epsilon = config.decimals == 0 ? 0.5 : 0.005;
    if (amount.abs() < epsilon) {
      return '${config.prefix}${_formatAmountNumber(0, config)}';
    }
    final sign = amount > 0 ? '+' : '-';
    return '$sign${config.prefix}${_formatAmountNumber(amount.abs(), config)}';
  }

  /// Backward-compatible wrapper delegating to [formatMoney] with [activeCurrencyCode].
  static String formatMyr(double amount) => formatMoney(amount);

  /// Backward-compatible wrapper delegating to [formatSignedMoney] with [activeCurrencyCode].
  static String formatSignedMyr(double amount, TransactionType type) =>
      formatSignedMoney(amount, type);

  /// Backward-compatible wrapper delegating to [formatSignedNetMoney] with [activeCurrencyCode].
  static String formatSignedNetMyr(double amount) =>
      formatSignedNetMoney(amount);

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

  /// Formats a `YYYY-MM` key into a readable month heading, e.g. `December 2026` or `2026年12月`.
  static String formatMonthLabel(String monthKey, {String? localeCode}) {
    final parsed = parseMonthKey(monthKey);
    if (parsed == null) return monthKey;
    if (localeCode != null && localeCode.toLowerCase().startsWith('zh')) {
      return '${parsed.year}年${parsed.month}月';
    }
    return _monthLabelFormat.format(parsed);
  }

  /// Formats a `YYYY-MM` key into a short month label, e.g. `Dec` or `12月`.
  static String formatShortMonthLabel(String monthKey, {String? localeCode}) {
    final parsed = parseMonthKey(monthKey);
    if (parsed == null) return monthKey;
    if (localeCode != null && localeCode.toLowerCase().startsWith('zh')) {
      return '${parsed.month}月';
    }
    return _shortMonthFormat.format(parsed);
  }

  /// Formats a date into `22 Dec 2026` or `2026年12月22日`.
  static String formatShortDate(DateTime date, {String? localeCode}) {
    if (localeCode != null && localeCode.toLowerCase().startsWith('zh')) {
      return '${date.year}年${date.month}月${date.day}日';
    }
    return _shortDateFormat.format(date);
  }

  /// Formats a day section header as `Today` / `今天`, `Yesterday` / `昨天`, or a short date.
  static String formatDayGroupHeader(
    DateTime date, {
    DateTime? now,
    String? localeCode,
  }) {
    final ref = now ?? DateTime.now();
    final targetDay = DateTime(date.year, date.month, date.day);
    final today = DateTime(ref.year, ref.month, ref.day);
    final yesterday = DateTime(ref.year, ref.month, ref.day - 1);
    final isZh =
        localeCode != null && localeCode.toLowerCase().startsWith('zh');

    if (targetDay == today) return isZh ? '今天' : 'Today';
    if (targetDay == yesterday) return isZh ? '昨天' : 'Yesterday';
    return formatShortDate(date, localeCode: localeCode);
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
