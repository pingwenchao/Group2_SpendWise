import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../models/category_item.dart';
import '../models/currency_config.dart';
import '../models/transaction_item.dart';
import '../models/user_profile.dart';
import '../utils/formatters.dart';
import 'budget_alert_service.dart';

class ReportExportService {
  const ReportExportService();

  static const _green = PdfColor.fromInt(0xff064e3b);
  static const _tint = PdfColor.fromInt(0xffeef7f4);

  List<TransactionItem> _monthly(String month, List<TransactionItem> items) {
    if (!RegExp(r'^\d{4}-(0[1-9]|1[0-2])$').hasMatch(month)) {
      throw ArgumentError.value(month, 'monthKey', 'Expected YYYY-MM');
    }
    return items.where((t) => !t.isDeleted && t.monthKey == month).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  // Keep user-entered spreadsheet cells literal, including formula prefixes.
  String _cell(String value) =>
      RegExp(r'^\s*[=+@-]').hasMatch(value) ? "'$value" : value;

  /// Pass the current account's transactions. Preserves full Unicode in CSV
  /// and includes original foreign currency columns when logged.
  String buildCsv({
    required String monthKey,
    required List<TransactionItem> transactions,
    required Map<String, CategoryItem> categoryById,
    String currencyCode = CurrencyCatalog.defaultCode,
  }) {
    final items = _monthly(monthKey, transactions);
    if (items.any((t) => t.uid != items.first.uid)) {
      throw ArgumentError('Export one account at a time.');
    }
    final code = CurrencyCatalog.normalizeCode(currencyCode);
    final baseConfig = CurrencyCatalog.byCode(code);
    final date = DateFormat('yyyy-MM-dd', 'en_US');
    final rows = [
      [
        'Date',
        'Type',
        'Category',
        'Amount ($code)',
        'Original Amount',
        'Original Currency',
        'Note',
        'Receipt Attached',
      ],
      for (final t in items)
        [
          date.format(t.date),
          t.type.label,
          _cell(categoryById[t.categoryId]?.name ?? 'Other'),
          t.amount.toStringAsFixed(baseConfig.decimals),
          t.hasOriginalCurrency
              ? t.originalAmount!.toStringAsFixed(
                  CurrencyCatalog.byCode(t.originalCurrency).decimals,
                )
              : '',
          t.hasOriginalCurrency
              ? CurrencyCatalog.normalizeCode(t.originalCurrency)
              : '',
          _cell(t.note),
          t.hasReceipt ? 'Yes' : 'No',
        ],
    ];
    return csv.encode(rows);
  }

  // Keep rows short enough to paginate, even for unbroken pasted notes.
  String _ascii(String text, {int max = 96}) {
    final original = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (original.isEmpty) return '-';
    final safe = original
        .replaceAll(RegExp(r'[^ -~]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (safe.isEmpty) return '[non-ASCII text - see CSV]';
    return safe.length > max ? '${safe.substring(0, max - 3)}...' : safe;
  }

  String _money(double amount, String code) =>
      SpendWiseFormatters.formatAsciiMoney(amount, currencyCode: code);

  pw.Widget _metric(String label, double amount, String code) => pw.Expanded(
        child: pw.Container(
          padding: const pw.EdgeInsets.all(12),
          color: _tint,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                label,
                style: const pw.TextStyle(fontSize: 10, color: _green),
              ),
              pw.SizedBox(height: 5),
              pw.FittedBox(
                fit: pw.BoxFit.scaleDown,
                child: pw.Text(
                  _money(amount, code),
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 16,
                    color: _green,
                  ),
                ),
              ),
            ],
          ),
        ),
      );

  pw.Widget _table(
    List<String> headers,
    List<List<String>> rows,
    List<double> widths,
    Set<int> numeric,
  ) {
    if (rows.isEmpty) return pw.Text('No entries this month.');
    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: rows,
      border: null,
      columnWidths: {
        for (var i = 0; i < widths.length; i++)
          i: pw.FlexColumnWidth(widths[i]),
      },
      headerAlignment: pw.Alignment.centerLeft,
      cellAlignment: pw.Alignment.centerLeft,
      cellAlignments: {for (final i in numeric) i: pw.Alignment.centerRight},
      headerStyle: pw.TextStyle(
        color: PdfColors.white,
        fontWeight: pw.FontWeight.bold,
        fontSize: 9,
      ),
      headerDecoration: const pw.BoxDecoration(color: _green),
      oddRowDecoration: const pw.BoxDecoration(color: _tint),
      cellStyle: const pw.TextStyle(fontSize: 9),
      cellPadding: const pw.EdgeInsets.all(6),
    );
  }

  Future<Uint8List> buildPdfBytes({
    required String monthKey,
    required UserProfile user,
    required List<TransactionItem> transactions,
    required Map<String, CategoryItem> categoryById,
    required List<BudgetEvaluation> budgetEvaluations,
    required double totalIncome,
    required double totalExpense,
    String? currencyCode,
  }) {
    final code = CurrencyCatalog.normalizeCode(currencyCode ?? user.currencyCode);
    final items = _monthly(
      monthKey,
      transactions,
    ).where((t) => t.uid == user.uid);
    final budgets = budgetEvaluations.where(
      (e) =>
          !e.budget.isDeleted &&
          e.budget.month == monthKey &&
          e.budget.uid == user.uid,
    );
    final date = DateFormat('dd MMM', 'en_US');
    final doc = pw.Document();
    final heading = pw.TextStyle(
      color: _green,
      fontSize: 14,
      fontWeight: pw.FontWeight.bold,
    );
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        header: (context) => pw.Container(
          color: _green,
          padding: const pw.EdgeInsets.all(14),
          margin: const pw.EdgeInsets.only(bottom: 14),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'SpendWise Monthly Summary',
                style: pw.TextStyle(
                  fontSize: 18,
                  color: PdfColors.white,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Text(
                monthKey,
                style: const pw.TextStyle(color: PdfColors.white),
              ),
            ],
          ),
        ),
        footer: (context) => pw.Padding(
          padding: const pw.EdgeInsets.only(top: 12),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Private  /  $code     Use CSV for full notes and original characters.',
              ),
              pw.Text('Page ${context.pageNumber} of ${context.pagesCount}'),
            ],
          ),
        ),
        build: (context) => [
          pw.Text('${_ascii(user.name)}  |  ${_ascii(user.email, max: 254)}'),
          pw.SizedBox(height: 14),
          pw.Row(
            children: [
              _metric('Income', totalIncome, code),
              pw.SizedBox(width: 8),
              _metric('Expenses', totalExpense, code),
              pw.SizedBox(width: 8),
              _metric('Balance', totalIncome - totalExpense, code),
            ],
          ),
          pw.SizedBox(height: 22),
          pw.Text('Budget usage', style: heading),
          pw.SizedBox(height: 8),
          _table(
            ['Budget', 'Spent', 'Limit', 'Used', 'Status'],
            [
              for (final e in budgets)
                [
                  _ascii(e.label),
                  _money(e.spent, code),
                  _money(e.budget.limitAmount, code),
                  '${e.percentage}%',
                  e.status.label,
                ],
            ],
            [3, 2, 2, 1.2, 2],
            {1, 2, 3},
          ),
          pw.NewPage(freeSpace: 90),
          pw.SizedBox(height: 22),
          pw.Text('Transactions', style: heading),
          pw.SizedBox(height: 8),
          _table(
            ['Date', 'Type', 'Category', 'Amount', 'Note', 'Receipt'],
            [
              for (final t in items)
                [
                  date.format(t.date),
                  t.type.label,
                  _ascii(categoryById[t.categoryId]?.name ?? 'Other'),
                  _money(t.amount, code),
                  _ascii(
                    t.hasOriginalCurrency
                        ? '${t.note} (${_money(t.originalAmount!, t.originalCurrency!)})'
                            .trim()
                        : t.note,
                  ),
                  t.hasReceipt ? 'Yes' : 'No',
                ],
            ],
            [1.2, 1.3, 1.8, 2.2, 3, 1.1],
            {3},
          ),
        ],
      ),
    );
    return doc.save();
  }

  Future<ShareResult> exportAndShareCsv({
    required String monthKey,
    required List<TransactionItem> transactions,
    required Map<String, CategoryItem> categoryById,
    String currencyCode = CurrencyCatalog.defaultCode,
  }) {
    final content = buildCsv(
      monthKey: monthKey,
      transactions: transactions,
      categoryById: categoryById,
      currencyCode: currencyCode,
    );
    // Prefix UTF-8 BOM so Microsoft Excel opens Chinese notes cleanly.
    return _share(monthKey, 'csv', utf8.encode('\uFEFF$content'));
  }

  Future<ShareResult> exportAndSharePdf({
    required String monthKey,
    required UserProfile user,
    required List<TransactionItem> transactions,
    required Map<String, CategoryItem> categoryById,
    required List<BudgetEvaluation> budgetEvaluations,
    required double totalIncome,
    required double totalExpense,
    String? currencyCode,
  }) async {
    final bytes = await buildPdfBytes(
      monthKey: monthKey,
      user: user,
      transactions: transactions,
      categoryById: categoryById,
      budgetEvaluations: budgetEvaluations,
      totalIncome: totalIncome,
      totalExpense: totalExpense,
      currencyCode: currencyCode,
    );
    return _share(monthKey, 'pdf', bytes);
  }

  Future<ShareResult> _share(
    String month,
    String extension,
    List<int> bytes,
  ) async {
    final temp = await getTemporaryDirectory();
    try {
      await for (final entity in temp.list()) {
        if (entity is Directory && entity.path.contains('spendwise-')) {
          final age = DateTime.now().difference(entity.statSync().modified);
          if (age > const Duration(hours: 1)) {
            await entity.delete(recursive: true);
          }
        }
      }
    } catch (_) {
      // Ignore best-effort temp cleanup failures.
    }

    final directory = await temp.createTemp('spendwise-');
    final file = File('${directory.path}/SpendWise-$month.$extension');
    await file.writeAsBytes(bytes, flush: true);
    return SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        subject: 'SpendWise Monthly Summary - $month',
        text: 'SpendWise $month report (${extension.toUpperCase()})',
      ),
    );
  }
}
