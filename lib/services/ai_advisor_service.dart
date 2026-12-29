import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/currency_config.dart';
import '../models/transaction_item.dart';
import 'ledger_context_builder.dart';

/// Injectable HTTP POST signature so unit tests can mock Gemini 3.5 Flash Lite
/// responses deterministically offline.
typedef GeminiPostHandler = Future<({int statusCode, String body})> Function(
  Uri uri,
  Map<String, String> headers,
  String body,
);

/// Single chat turn rendered inside `AiAssistantScreen`.
class AiChatMessage {
  final String id;
  final bool isUser;
  final String text;
  final DateTime timestamp;
  final bool isOfflineFallback;
  final QuickExpenseParseResult? suggestedExpense;

  const AiChatMessage({
    required this.id,
    required this.isUser,
    required this.text,
    required this.timestamp,
    this.isOfflineFallback = false,
    this.suggestedExpense,
  });
}

/// Structured transaction draft extracted from natural-language quick input
/// (via Gemini 3.5 Flash Lite JSON output or bilingual offline fallback).
class QuickExpenseParseResult {
  final TransactionType type;
  final double? amount;
  final String? currencyCode;
  final String? categoryHint;
  final DateTime? date;
  final String? note;
  final bool usedCloudAi;
  final String? errorMessage;

  const QuickExpenseParseResult({
    this.type = TransactionType.expense,
    this.amount,
    this.currencyCode,
    this.categoryHint,
    this.date,
    this.note,
    this.usedCloudAi = false,
    this.errorMessage,
  });

  bool get isSuccess => amount != null && amount! > 0;
}

/// Reply returned by [AiAdvisorService.askLedgerQuestion].
class AiChatReply {
  final String text;
  final bool usedCloudAi;
  final String? fallbackReason;

  const AiChatReply({
    required this.text,
    required this.usedCloudAi,
    this.fallbackReason,
  });
}

/// Structured receipt extraction payload returned by Gemini Vision.
class ReceiptScanResult {
  final double? amount;
  final String? currencyCode;
  final DateTime? date;
  final String? merchantNote;
  final String? suggestedCategoryName;
  final double? confidence;
  final String? errorMessage;

  const ReceiptScanResult({
    this.amount,
    this.currencyCode,
    this.date,
    this.merchantNote,
    this.suggestedCategoryName,
    this.confidence,
    this.errorMessage,
  });

  bool get isSuccess =>
      errorMessage == null &&
      (amount != null || (merchantNote != null && merchantNote!.isNotEmpty));
}

/// Google Gemini 3.5 Flash Lite REST client for:
/// 1. Grounded multi-turn financial Q&A with deterministic offline fallback.
/// 2. Multimodal receipt photo parsing into structured transaction fields.
class AiAdvisorService {
  static const String buildTimeApiKey = String.fromEnvironment('GEMINI_API_KEY');
  static const String modelName = 'gemini-3.5-flash-lite';
  static const Duration requestTimeout = Duration(seconds: 20);
  static const String noApiKeyCode = 'NO_API_KEY';

  final GeminiPostHandler _postHandler;
  final String _defaultApiKey;

  AiAdvisorService({
    GeminiPostHandler? postHandler,
    String? defaultApiKey,
  })  : _postHandler = postHandler ?? _defaultPost,
        _defaultApiKey = (defaultApiKey ?? buildTimeApiKey).trim();

  static Uri get _endpoint => Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$modelName:generateContent',
      );

  static Future<({int statusCode, String body})> _defaultPost(
    Uri uri,
    Map<String, String> headers,
    String body,
  ) async {
    final client = HttpClient()..connectionTimeout = requestTimeout;
    try {
      final request = await client.postUrl(uri).timeout(requestTimeout);
      headers.forEach(request.headers.set);
      request.add(utf8.encode(body));
      final response = await request.close().timeout(requestTimeout);
      final responseBody =
          await response.transform(utf8.decoder).join().timeout(requestTimeout);
      return (statusCode: response.statusCode, body: responseBody);
    } finally {
      client.close(force: true);
    }
  }

  String _resolveApiKey(String? overrideApiKey) {
    final override = overrideApiKey?.trim() ?? '';
    if (override.isNotEmpty) return override;
    return _defaultApiKey;
  }

  bool hasEffectiveApiKey({String? overrideApiKey}) =>
      _resolveApiKey(overrideApiKey).isNotEmpty;

  static final RegExp _quickLogTriggerPattern = RegExp(
    r'(记一笔|帮我记|记账|花了|买了|消费|支出|收到|收入|到账|发了|'
    r'\blog\b|\bspent\b|\bpaid\b|\bbought\b|\breceived\b)',
    caseSensitive: false,
  );

  static final RegExp _amountHintPattern = RegExp(r'\d+(?:[.,]\d+)?');

  /// Lightweight heuristic to surface a 1-tap Chat-to-Log action when a chat
  /// message describes an expense or income to record.
  static bool looksLikeQuickLogIntent(String text) {
    final cleaned = text.trim();
    if (cleaned.isEmpty || cleaned.length > 140) return false;
    if (cleaned.contains('?') || cleaned.contains('？')) return false;
    return _quickLogTriggerPattern.hasMatch(cleaned) &&
        _amountHintPattern.hasMatch(cleaned);
  }

  /// Parses natural-language expense/income text using Gemini 3.5 Flash Lite
  /// JSON mode when available, automatically falling back to
  /// [parseQuickExpenseOffline] so quick logging works reliably offline.
  Future<QuickExpenseParseResult> parseQuickExpenseText({
    required String text,
    required List<String> categoryNames,
    required String baseCurrencyCode,
    required DateTime now,
    String? overrideApiKey,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return const QuickExpenseParseResult(errorMessage: 'EMPTY_TEXT');
    }

    final normalizedBase = CurrencyCatalog.normalizeCode(baseCurrencyCode);
    final apiKey = _resolveApiKey(overrideApiKey);
    if (apiKey.isEmpty) {
      return parseQuickExpenseOffline(
        text: trimmed,
        categoryNames: categoryNames,
        baseCurrencyCode: normalizedBase,
        now: now,
      );
    }

    final todayIso =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final supportedCodes =
        CurrencyCatalog.supported.map((c) => c.code).join(', ');
    final categoriesList = categoryNames.join(', ');
    final prompt =
        'Parse this short personal finance note into ONLY a JSON object with keys: '
        '"type" ("expense" or "income"), '
        '"amount" (positive number), '
        '"currency" (one of: $supportedCodes; default "$normalizedBase"), '
        '"category" (best exact match from: [$categoriesList]), '
        '"date" (string "YYYY-MM-DD", today is $todayIso), '
        '"note" (concise 2-6 word merchant/item description).\n'
        'Input: "$trimmed"';

    final requestBody = jsonEncode({
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': prompt},
          ],
        },
      ],
      'generationConfig': {
        'temperature': 0.1,
        'maxOutputTokens': 220,
        'responseMimeType': 'application/json',
      },
    });

    try {
      final response = await _postHandler(
        _endpoint,
        {
          'content-type': 'application/json; charset=utf-8',
          'x-goog-api-key': apiKey,
        },
        requestBody,
      ).timeout(requestTimeout);

      if (response.statusCode == 200) {
        final rawText = _extractCandidateText(response.body);
        if (rawText != null && rawText.isNotEmpty) {
          final parsed = _parseQuickExpenseJson(
            rawText: rawText,
            categoryNames: categoryNames,
            baseCurrencyCode: normalizedBase,
            fallbackDate: now,
          );
          if (parsed != null && parsed.isSuccess) {
            return parsed;
          }
        }
      }
    } catch (_) {
      // Gracefully fall through to deterministic offline parser.
    }

    return parseQuickExpenseOffline(
      text: trimmed,
      categoryNames: categoryNames,
      baseCurrencyCode: normalizedBase,
      now: now,
    );
  }

  QuickExpenseParseResult? _parseQuickExpenseJson({
    required String rawText,
    required List<String> categoryNames,
    required String baseCurrencyCode,
    required DateTime fallbackDate,
  }) {
    String cleaned = rawText.trim();
    if (cleaned.startsWith('```')) {
      cleaned = cleaned
          .replaceFirst(RegExp(r'^```(?:json)?\s*', caseSensitive: false), '')
          .replaceFirst(RegExp(r'\s*```$'), '')
          .trim();
    }
    try {
      final decoded = jsonDecode(cleaned);
      if (decoded is! Map<String, dynamic>) return null;

      final rawAmount = decoded['amount'];
      double? amount;
      if (rawAmount is num && rawAmount.isFinite && rawAmount > 0) {
        amount = (rawAmount.toDouble() * 100).round() / 100.0;
      } else if (rawAmount is String) {
        final p = double.tryParse(rawAmount.replaceAll(',', '').trim());
        if (p != null && p.isFinite && p > 0) {
          amount = (p * 100).round() / 100.0;
        }
      }
      if (amount == null) return null;

      final rawType = (decoded['type'] ?? 'expense').toString().toLowerCase();
      final type = rawType == 'income'
          ? TransactionType.income
          : TransactionType.expense;

      String currencyCode = baseCurrencyCode;
      final rawCurr = (decoded['currency'] ?? decoded['currencyCode'])
          ?.toString()
          .trim()
          .toUpperCase();
      if (rawCurr != null &&
          CurrencyCatalog.supported.any((c) => c.code == rawCurr)) {
        currencyCode = rawCurr;
      }

      DateTime date = fallbackDate;
      final rawDate = decoded['date'];
      if (rawDate is String) {
        final m =
            RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(rawDate.trim());
        if (m != null) {
          final y = int.parse(m.group(1)!);
          final mo = int.parse(m.group(2)!);
          final d = int.parse(m.group(3)!);
          if (mo >= 1 && mo <= 12 && d >= 1 && d <= 31) {
            date = DateTime(y, mo, d, fallbackDate.hour, fallbackDate.minute);
          }
        }
      }

      String? categoryHint;
      final rawCat = decoded['category'];
      if (rawCat is String && rawCat.trim().isNotEmpty) {
        final lower = rawCat.trim().toLowerCase();
        for (final name in categoryNames) {
          if (name.trim().toLowerCase() == lower) {
            categoryHint = name;
            break;
          }
        }
        categoryHint ??= rawCat.trim();
      }

      final rawNote = decoded['note']?.toString().trim() ?? '';
      final note = rawNote.isEmpty
          ? null
          : (rawNote.length > 60 ? rawNote.substring(0, 60) : rawNote);

      return QuickExpenseParseResult(
        type: type,
        amount: amount,
        currencyCode: currencyCode,
        categoryHint: categoryHint,
        date: date,
        note: note,
        usedCloudAi: true,
      );
    } catch (_) {
      return null;
    }
  }

  /// Deterministic bilingual EN/ZH fallback parser so AI Quick Log works
  /// instantaneously even offline or without an API key.
  static QuickExpenseParseResult parseQuickExpenseOffline({
    required String text,
    required List<String> categoryNames,
    required String baseCurrencyCode,
    required DateTime now,
  }) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return const QuickExpenseParseResult(errorMessage: 'EMPTY_TEXT');
    }
    final normalizedBase = CurrencyCatalog.normalizeCode(baseCurrencyCode);
    final lower = trimmed.toLowerCase();

    // 1. Detect income vs expense.
    const incomeKeywords = [
      '收到',
      '工资',
      '生活费',
      '转账',
      '奖学金',
      '兼职',
      '收入',
      '发薪',
      '退款',
      '报销',
      '进账',
      'allowance',
      'salary',
      'income',
      'received',
      'scholarship',
      'refund',
      'bonus',
      'stipend',
      'part-time',
      'part time',
      'paycheck',
    ];
    final isIncome = incomeKeywords.any(lower.contains);
    final type = isIncome ? TransactionType.income : TransactionType.expense;

    // 2. Detect explicit currency code / symbol.
    String currency = normalizedBase;
    if (RegExp(r'\bMYR\b|\bRM\b', caseSensitive: false).hasMatch(trimmed)) {
      currency = 'MYR';
    } else if (RegExp(r'\bSGD\b|S\$', caseSensitive: false).hasMatch(trimmed)) {
      currency = 'SGD';
    } else if (RegExp(r'\bUSD\b|US\$|\$', caseSensitive: false)
        .hasMatch(trimmed)) {
      currency = 'USD';
    } else if (RegExp(r'\bCNY\b|\bRMB\b|¥|￥|人民币|元|块', caseSensitive: false)
        .hasMatch(trimmed)) {
      currency = 'CNY';
    } else if (RegExp(r'\bEUR\b|€', caseSensitive: false).hasMatch(trimmed)) {
      currency = 'EUR';
    } else if (RegExp(r'\bGBP\b|£', caseSensitive: false).hasMatch(trimmed)) {
      currency = 'GBP';
    } else if (RegExp(r'\bJPY\b|日元', caseSensitive: false).hasMatch(trimmed)) {
      currency = 'JPY';
    } else if (RegExp(r'\bTHB\b|泰铢', caseSensitive: false).hasMatch(trimmed)) {
      currency = 'THB';
    } else if (RegExp(r'\bKRW\b|韩元', caseSensitive: false).hasMatch(trimmed)) {
      currency = 'KRW';
    } else if (RegExp(r'\bIDR\b', caseSensitive: false).hasMatch(trimmed)) {
      currency = 'IDR';
    }

    // 3. Detect explicit or relative date (strip ISO dates before amount scan).
    DateTime date = now;
    String amountSource = trimmed;
    final isoMatch =
        RegExp(r'\b(\d{4})-(\d{2})-(\d{2})\b').firstMatch(trimmed);
    if (isoMatch != null) {
      final y = int.parse(isoMatch.group(1)!);
      final mo = int.parse(isoMatch.group(2)!);
      final d = int.parse(isoMatch.group(3)!);
      if (mo >= 1 && mo <= 12 && d >= 1 && d <= 31) {
        date = DateTime(y, mo, d, now.hour, now.minute);
      }
      amountSource = amountSource.replaceRange(isoMatch.start, isoMatch.end, ' ');
    } else if (lower.contains('前天')) {
      date = now.subtract(const Duration(days: 2));
    } else if (lower.contains('昨天') ||
        lower.contains('昨晚') ||
        lower.contains('昨夜') ||
        lower.contains('yesterday')) {
      date = now.subtract(const Duration(days: 1));
    }

    // 4. Extract numeric amount (supports commas & decimals).
    double? amount;
    String? matchedAmountToken;
    final numMatch =
        RegExp(r'(?<!\d)(\d{1,3}(?:,\d{3})+|\d+)(?:\.(\d{1,2}))?(?!\d)')
            .firstMatch(amountSource);
    if (numMatch != null) {
      matchedAmountToken = numMatch.group(0);
      final normalized = matchedAmountToken!.replaceAll(',', '');
      final parsed = double.tryParse(normalized);
      if (parsed != null && parsed.isFinite && parsed > 0) {
        amount = (parsed * 100).round() / 100.0;
      }
    }

    // 5. Match best category from categoryNames via bilingual keyword rules.
    String? matchCategoryName(List<String> candidates) {
      for (final target in candidates) {
        final tl = target.toLowerCase();
        for (final name in categoryNames) {
          if (name.trim().toLowerCase() == tl) return name;
        }
      }
      for (final target in candidates) {
        final tl = target.toLowerCase();
        for (final name in categoryNames) {
          if (name.trim().toLowerCase().contains(tl)) return name;
        }
      }
      return null;
    }

    final categoryRules = <({List<String> keywords, List<String> targets})>[
      (
        keywords: [
          'allowance',
          '生活费',
          '奖学金',
          'scholarship',
          'stipend',
          '父母',
        ],
        targets: ['allowance', 'income', 'other'],
      ),
      (
        keywords: ['salary', '工资', '发薪', '兼职', 'part-time', 'bonus', '报销'],
        targets: ['salary', 'allowance', 'income', 'other'],
      ),
      (
        keywords: [
          '午饭',
          '午餐',
          '晚饭',
          '晚餐',
          '早饭',
          '早餐',
          '夜宵',
          '奶茶',
          '咖啡',
          '饭',
          '面',
          '椰浆饭',
          'mamak',
          'nasi',
          'food',
          'lunch',
          'dinner',
          'breakfast',
          'coffee',
          'starbucks',
          'cafe',
          'restaurant',
          'kfc',
          'mcd',
          'tea',
          'snack',
          'grocery',
          'groceries',
        ],
        targets: ['food', 'dining'],
      ),
      (
        keywords: [
          'grab',
          'uber',
          'taxi',
          'bus',
          'mrt',
          'lrt',
          'train',
          'fuel',
          'petrol',
          'parking',
          'toll',
          '打车',
          '地铁',
          '公交',
          '加油',
          '停车',
          '高铁',
          '机票',
          '车费',
          '交通',
          'transport',
        ],
        targets: ['transport', 'travel'],
      ),
      (
        keywords: [
          'rent',
          '房租',
          '水电',
          '网费',
          '宿舍',
          '电费',
          '水费',
          'wifi',
          'electric',
          'utility',
          'utilities',
          'housing',
          'hostel',
          'room',
        ],
        targets: ['rent', 'housing', 'bills', 'utilities'],
      ),
      (
        keywords: [
          'book',
          'tuition',
          '学费',
          '书本',
          '打印',
          '文具',
          '课程',
          'course',
          'exam',
          'study',
          'stationery',
          'print',
        ],
        targets: ['study', 'education'],
      ),
      (
        keywords: [
          'shopping',
          'shopee',
          'lazada',
          'taobao',
          '淘宝',
          '买衣服',
          '衣服',
          '鞋',
          '日用品',
          '购物',
          'mall',
          'clothes',
        ],
        targets: ['shopping'],
      ),
      (
        keywords: [
          'movie',
          'cinema',
          'netflix',
          'spotify',
          'game',
          '电影',
          '游戏',
          'ktv',
          '娱乐',
          '订阅',
          'concert',
          'gym',
        ],
        targets: ['entertainment', 'fun', 'leisure'],
      ),
      (
        keywords: [
          'doctor',
          'clinic',
          'hospital',
          'medicine',
          'pharmacy',
          '看病',
          '药',
          '医院',
          '诊所',
          'health',
          'medical',
        ],
        targets: ['health', 'medical'],
      ),
    ];

    String? matchedCategory;
    for (final rule in categoryRules) {
      if (rule.keywords.any(lower.contains)) {
        matchedCategory = matchCategoryName(rule.targets);
        if (matchedCategory != null) break;
      }
    }
    matchedCategory ??= isIncome
        ? matchCategoryName(['allowance', 'salary', 'income', 'other'])
        : matchCategoryName(['food', 'other']);

    // 6. Build concise note by stripping matched amount, currency, & filler.
    var note = trimmed;
    if (matchedAmountToken != null) {
      note = note.replaceFirst(matchedAmountToken, ' ');
    }
    note = note
        .replaceAll(
          RegExp(
            r'\b(MYR|RM|SGD|USD|CNY|RMB|EUR|GBP|JPY|THB|KRW|IDR)\b|US\$|S\$|¥|￥|€|£',
            caseSensitive: false,
          ),
          ' ',
        )
        .replaceAll(RegExp(r'\b\d{4}-\d{2}-\d{2}\b'), ' ')
        .replaceAll(
          RegExp(
            r'^(?:帮我记一笔|帮我记|记一笔|记账|花了|消费|昨天|昨晚|昨夜|前天|今天|yesterday)\s*',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(RegExp(r'[元块]$'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (note.isEmpty) {
      note = trimmed;
    }
    if (note.length > 60) {
      note = note.substring(0, 60);
    }

    return QuickExpenseParseResult(
      type: type,
      amount: amount,
      currencyCode: currency,
      categoryHint: matchedCategory,
      date: date,
      note: note,
      usedCloudAi: false,
      errorMessage: amount == null ? 'NO_AMOUNT_FOUND' : null,
    );
  }

  /// Sends a ledger-grounded question to Gemini 3.5 Flash Lite, automatically
  /// falling back to [LedgerContextBuilder.answerOffline] if no key is set or
  /// the network request fails.
  Future<AiChatReply> askLedgerQuestion({
    required String question,
    required LedgerSummaryContext context,
    required List<AiChatMessage> history,
    required String languageCode,
    String? overrideApiKey,
  }) async {
    final trimmedQuestion = question.trim();
    final isZh = languageCode.toLowerCase().startsWith('zh');
    final apiKey = _resolveApiKey(overrideApiKey);

    if (apiKey.isEmpty) {
      return AiChatReply(
        text: LedgerContextBuilder.answerOffline(
          question: trimmedQuestion,
          context: context,
          languageCode: languageCode,
        ),
        usedCloudAi: false,
        fallbackReason: noApiKeyCode,
      );
    }

    final systemPrompt = isZh
        ? '你是 SpendWise 的学生财务顾问。请严格只使用用户提供的 JSON 账本数据回答，绝对不要编造任何金额、分类或日期。'
            '回答要简洁、实用、友好（不超过 180 字，使用清晰要点），并且务必全程使用简体中文。'
        : 'You are SpendWise AI, a friendly personal finance advisor for university students. '
            'Answer ONLY using the exact numbers in the provided JSON ledger snapshot; never fabricate amounts, categories, or dates. '
            'Keep answers concise, practical, and clearly formatted (under 150 words) in English.';

    final contents = <Map<String, dynamic>>[];
    final recentTurns =
        history.length > 6 ? history.sublist(history.length - 6) : history;
    for (final msg in recentTurns) {
      if (msg.text.trim().isEmpty) continue;
      contents.add({
        'role': msg.isUser ? 'user' : 'model',
        'parts': [
          {'text': msg.text.trim()},
        ],
      });
    }

    contents.add({
      'role': 'user',
      'parts': [
        {
          'text': 'Ledger snapshot (JSON, exact figures):\n'
              '${context.toPromptJson()}\n\n'
              'Question: $trimmedQuestion',
        },
      ],
    });

    final requestBody = jsonEncode({
      'systemInstruction': {
        'parts': [
          {'text': systemPrompt},
        ],
      },
      'contents': contents,
      'generationConfig': {
        'temperature': 0.3,
        'maxOutputTokens': 512,
      },
    });

    try {
      final response = await _postHandler(
        _endpoint,
        {
          'content-type': 'application/json; charset=utf-8',
          'x-goog-api-key': apiKey,
        },
        requestBody,
      ).timeout(requestTimeout);

      if (response.statusCode != 200) {
        return AiChatReply(
          text: LedgerContextBuilder.answerOffline(
            question: trimmedQuestion,
            context: context,
            languageCode: languageCode,
          ),
          usedCloudAi: false,
          fallbackReason: 'http_${response.statusCode}',
        );
      }

      final extracted = _extractCandidateText(response.body);
      if (extracted == null || extracted.isEmpty) {
        return AiChatReply(
          text: LedgerContextBuilder.answerOffline(
            question: trimmedQuestion,
            context: context,
            languageCode: languageCode,
          ),
          usedCloudAi: false,
          fallbackReason: 'empty_response',
        );
      }

      return AiChatReply(text: extracted, usedCloudAi: true);
    } catch (_) {
      return AiChatReply(
        text: LedgerContextBuilder.answerOffline(
          question: trimmedQuestion,
          context: context,
          languageCode: languageCode,
        ),
        usedCloudAi: false,
        fallbackReason: 'network_error',
      );
    }
  }

  static String _detectMimeType(Uint8List bytes) {
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return 'image/png';
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return 'image/webp';
    }
    return 'image/jpeg';
  }

  /// Extracts transaction fields from a receipt photo using Gemini 3.5 Flash Lite
  /// multimodal JSON output.
  Future<ReceiptScanResult> extractReceiptFromImage({
    required Uint8List imageBytes,
    required List<String> categoryNames,
    required String baseCurrencyCode,
    String? overrideApiKey,
  }) async {
    if (imageBytes.isEmpty) {
      return const ReceiptScanResult(errorMessage: 'EMPTY_IMAGE');
    }

    final apiKey = _resolveApiKey(overrideApiKey);
    if (apiKey.isEmpty) {
      return const ReceiptScanResult(errorMessage: noApiKeyCode);
    }

    final supportedCodes =
        CurrencyCatalog.supported.map((c) => c.code).join(', ');
    final categoriesList = categoryNames.join(', ');
    final prompt =
        'Analyze this receipt image and return ONLY a JSON object with keys: '
        '"amount" (number, grand total paid, null if unreadable), '
        '"currencyCode" (one of: $supportedCodes; default "$baseCurrencyCode" if unclear), '
        '"date" (string "YYYY-MM-DD" or null), '
        '"merchantNote" (short merchant/summary max 60 chars, null if unclear), '
        '"suggestedCategoryName" (best exact match from: [$categoriesList], or null), '
        '"confidence" (number between 0.0 and 1.0).';

    final requestBody = jsonEncode({
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': prompt},
            {
              'inlineData': {
                'mimeType': _detectMimeType(imageBytes),
                'data': base64Encode(imageBytes),
              },
            },
          ],
        },
      ],
      'generationConfig': {
        'responseMimeType': 'application/json',
        'temperature': 0.1,
      },
    });

    try {
      final response = await _postHandler(
        _endpoint,
        {
          'content-type': 'application/json; charset=utf-8',
          'x-goog-api-key': apiKey,
        },
        requestBody,
      ).timeout(requestTimeout);

      if (response.statusCode != 200) {
        return ReceiptScanResult(errorMessage: 'HTTP_${response.statusCode}');
      }

      final text = _extractCandidateText(response.body);
      if (text == null || text.isEmpty) {
        return const ReceiptScanResult(errorMessage: 'EMPTY_RESPONSE');
      }

      return _parseReceiptJson(
        rawText: text,
        categoryNames: categoryNames,
        baseCurrencyCode: baseCurrencyCode,
      );
    } catch (_) {
      return const ReceiptScanResult(errorMessage: 'NETWORK_ERROR');
    }
  }

  String? _extractCandidateText(String responseBody) {
    try {
      final decoded = jsonDecode(responseBody);
      if (decoded is! Map<String, dynamic>) return null;
      final candidates = decoded['candidates'];
      if (candidates is! List || candidates.isEmpty) return null;
      final first = candidates.first;
      if (first is! Map<String, dynamic>) return null;
      final content = first['content'];
      if (content is! Map<String, dynamic>) return null;
      final parts = content['parts'];
      if (parts is! List || parts.isEmpty) return null;
      final buffer = StringBuffer();
      for (final part in parts) {
        if (part is Map<String, dynamic> && part['text'] is String) {
          buffer.write(part['text'] as String);
        }
      }
      final result = buffer.toString().trim();
      return result.isEmpty ? null : result;
    } catch (_) {
      return null;
    }
  }

  ReceiptScanResult _parseReceiptJson({
    required String rawText,
    required List<String> categoryNames,
    required String baseCurrencyCode,
  }) {
    String cleaned = rawText.trim();
    if (cleaned.startsWith('```')) {
      cleaned = cleaned
          .replaceFirst(RegExp(r'^```(?:json)?\s*', caseSensitive: false), '')
          .replaceFirst(RegExp(r'\s*```$'), '')
          .trim();
    }

    try {
      final decoded = jsonDecode(cleaned);
      if (decoded is! Map<String, dynamic>) {
        return const ReceiptScanResult(errorMessage: 'INVALID_JSON');
      }

      double? amount;
      final rawAmount = decoded['amount'];
      if (rawAmount is num && rawAmount.isFinite && rawAmount > 0) {
        amount = (rawAmount.toDouble() * 100).round() / 100.0;
      } else if (rawAmount is String) {
        final parsed = double.tryParse(rawAmount.trim());
        if (parsed != null && parsed.isFinite && parsed > 0) {
          amount = (parsed * 100).round() / 100.0;
        }
      }

      String? currencyCode;
      final rawCurrency = decoded['currencyCode'];
      if (rawCurrency is String && rawCurrency.trim().isNotEmpty) {
        final upper = rawCurrency.trim().toUpperCase();
        final matched = CurrencyCatalog.supported.any((c) => c.code == upper);
        currencyCode = matched ? upper : baseCurrencyCode.toUpperCase();
      }

      DateTime? date;
      final rawDate = decoded['date'];
      if (rawDate is String) {
        final match =
            RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(rawDate.trim());
        if (match != null) {
          final y = int.parse(match.group(1)!);
          final m = int.parse(match.group(2)!);
          final d = int.parse(match.group(3)!);
          if (m >= 1 && m <= 12 && d >= 1 && d <= 31) {
            date = DateTime(y, m, d, 12, 0);
          }
        }
      }

      String? merchantNote;
      final rawNote = decoded['merchantNote'];
      if (rawNote is String && rawNote.trim().isNotEmpty) {
        final trimmed = rawNote.trim();
        merchantNote =
            trimmed.length > 80 ? trimmed.substring(0, 80) : trimmed;
      }

      String? matchedCategory;
      final rawCat = decoded['suggestedCategoryName'];
      if (rawCat is String && rawCat.trim().isNotEmpty) {
        final lower = rawCat.trim().toLowerCase();
        for (final name in categoryNames) {
          if (name.trim().toLowerCase() == lower) {
            matchedCategory = name;
            break;
          }
        }
      }

      double? confidence;
      final rawConf = decoded['confidence'];
      if (rawConf is num && rawConf.isFinite) {
        confidence = rawConf.toDouble().clamp(0.0, 1.0);
      }

      if (amount == null && merchantNote == null) {
        return const ReceiptScanResult(errorMessage: 'UNREADABLE_RECEIPT');
      }

      return ReceiptScanResult(
        amount: amount,
        currencyCode: currencyCode,
        date: date,
        merchantNote: merchantNote,
        suggestedCategoryName: matchedCategory,
        confidence: confidence,
      );
    } catch (_) {
      return const ReceiptScanResult(errorMessage: 'INVALID_JSON');
    }
  }
}
