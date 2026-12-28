import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../models/currency_config.dart';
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

  const AiChatMessage({
    required this.id,
    required this.isUser,
    required this.text,
    required this.timestamp,
    this.isOfflineFallback = false,
  });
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
