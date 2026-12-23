import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../models/currency_config.dart';

/// Accessible Text-to-Speech monthly summary narrator built on `flutter_tts`
/// (Week 11 pattern).
///
/// Supports English and Simplified Chinese spoken summaries and dynamic
/// currency names. Every platform plugin call is guarded with `try/catch` so
/// headless CI runs, widget tests, and emulators without a TTS engine never
/// throw `MissingPluginException` or crash the app.
class TtsSummaryService extends ChangeNotifier {
  final FlutterTts _flutterTts;

  bool _isInitialized = false;
  bool _isSpeaking = false;
  bool _isStopping = false;
  bool _isDisposed = false;
  String _selectedLanguageGroup = '';
  int _playbackToken = 0;
  String? _lastError;

  TtsSummaryService({FlutterTts? flutterTts})
      : _flutterTts = flutterTts ?? FlutterTts();

  bool get isSpeaking => _isSpeaking;

  String? get lastError => _lastError;

  /// Builds a concise, natural spoken summary of a monthly financial snapshot
  /// in English (`'en'`) or Simplified Chinese (`'zh'`).
  static String buildMonthlySummaryScript({
    required String monthLabel,
    required double totalIncome,
    required double totalExpense,
    required double netBalance,
    required String budgetStatusText,
    String languageCode = 'en',
    String currencyCode = CurrencyCatalog.defaultCode,
  }) {
    final currency = CurrencyCatalog.byCode(currencyCode);
    final isZh = languageCode.toLowerCase().startsWith('zh');
    final unit = currency.spokenUnit(languageCode);

    if (isZh) {
      final cleanMonth = monthLabel.trim().isEmpty ? '本月' : monthLabel.trim();
      final incomeText = _formatSpokenAmount(totalIncome, currency.decimals);
      final expenseText = _formatSpokenAmount(totalExpense, currency.decimals);
      final balanceText = netBalance < 0
          ? '负${_formatSpokenAmount(netBalance, currency.decimals)}'
          : _formatSpokenAmount(netBalance, currency.decimals);
      final cleanStatus =
          budgetStatusText.trim().isEmpty ? '正常' : budgetStatusText.trim();
      return '$cleanMonth，你的总收入为$incomeText$unit，总支出为$expenseText$unit，'
          '结余为$balanceText$unit。当前预算状态为：$cleanStatus。';
    }

    final String cleanMonth =
        monthLabel.trim().isEmpty ? 'this month' : monthLabel.trim();
    final String incomeText = _formatSpokenAmount(totalIncome, currency.decimals);
    final String expenseText =
        _formatSpokenAmount(totalExpense, currency.decimals);
    final String balanceText = netBalance < 0
        ? 'minus ${_formatSpokenAmount(netBalance, currency.decimals)}'
        : _formatSpokenAmount(netBalance, currency.decimals);
    final String cleanStatus = budgetStatusText.trim().isEmpty
        ? 'On Track'
        : budgetStatusText.trim();

    return 'In $cleanMonth, your total income is $incomeText $unit, '
        'expenses are $expenseText $unit, leaving a net balance of '
        '$balanceText $unit. Your budget status is $cleanStatus.';
  }

  static String _formatSpokenAmount(double amount, int decimals) {
    if (decimals == 0) {
      return amount.abs().round().toString();
    }
    final double rounded = (amount.abs() * 100).round() / 100;
    if (rounded == rounded.truncateToDouble()) {
      return rounded.toInt().toString();
    }
    return rounded.toStringAsFixed(2);
  }

  /// Configures volume (`1.0`), speech rate (`0.48`), pitch (`1.0`), language
  /// fallback, and lifecycle handlers.
  Future<void> init({String languageCode = 'en'}) async {
    if (_isDisposed) return;
    final group = languageCode.toLowerCase().startsWith('zh') ? 'zh' : 'en';

    try {
      if (_selectedLanguageGroup != group) {
        await _selectPreferredLanguage(group);
        _selectedLanguageGroup = group;
      }

      if (_isInitialized) return;

      try {
        await _flutterTts.setVolume(1.0);
      } catch (_) {}
      try {
        await _flutterTts.setSpeechRate(0.48);
      } catch (_) {}
      try {
        await _flutterTts.setPitch(1.0);
      } catch (_) {}
      try {
        await _flutterTts.awaitSpeakCompletion(false);
      } catch (_) {}

      _flutterTts.setStartHandler(() {
        if (!_isStopping) {
          _setSpeaking(true);
        }
      });
      _flutterTts.setCompletionHandler(() {
        if (!_isStopping) {
          _setSpeaking(false);
        }
      });
      _flutterTts.setCancelHandler(() {
        if (!_isStopping) {
          _setSpeaking(false);
        }
      });
      _flutterTts.setErrorHandler((dynamic message) {
        _lastError = message?.toString();
        if (!_isStopping) {
          _setSpeaking(false);
        }
      });

      _isInitialized = true;
    } catch (e) {
      _lastError = e.toString();
      _setSpeaking(false);
    }
  }

  Future<void> _selectPreferredLanguage(String group) async {
    final candidates = group == 'zh'
        ? const ['zh-CN', 'zh-SG', 'zh-TW', 'zh']
        : const ['en-US', 'en-GB', 'en-AU', 'en'];
    for (final lang in candidates) {
      try {
        final dynamic available = await _flutterTts.isLanguageAvailable(lang);
        if (available == true || available == 1) {
          await _flutterTts.setLanguage(lang);
          return;
        }
      } catch (_) {
        // Continue trying the next fallback locale.
      }
    }
    try {
      final dynamic langs = await _flutterTts.getLanguages;
      if (langs is Iterable) {
        for (final entry in langs) {
          final code = entry?.toString() ?? '';
          if (code.toLowerCase().startsWith(group)) {
            await _flutterTts.setLanguage(code);
            return;
          }
        }
      }
    } catch (_) {
      // Ignore unsupported getLanguages calls on headless/older engines.
    }
    // Leave the device's default installed TTS voice active when the requested
    // pack is unavailable (e.g., domestic ROMs without Google Speech Services).
  }

  /// Stops any active narration and speaks [text]. Safe in test/headless
  /// environments where no native TTS engine is attached.
  Future<bool> speakSummary(String text, {String languageCode = 'en'}) async {
    _lastError = null;
    if (_isDisposed) return false;
    final String trimmed = text.trim();
    if (trimmed.isEmpty) return false;

    final int token = ++_playbackToken;
    await init(languageCode: languageCode);

    _isStopping = true;
    try {
      await _flutterTts.stop();
    } catch (e) {
      _lastError = e.toString();
    } finally {
      _isStopping = false;
    }

    if (_isDisposed || token != _playbackToken) return false;

    try {
      _setSpeaking(true);
      final dynamic result = await _flutterTts.speak(trimmed);
      if (token != _playbackToken) return false;
      if (result == 0 || result == -1 || result == false) {
        _lastError =
            'No Text-to-Speech engine available on this device. Check Android Settings > Accessibility > Text-to-speech.';
        _setSpeaking(false);
        return false;
      }
      return true;
    } catch (e) {
      _lastError = e.toString();
      _setSpeaking(false);
      return false;
    }
  }

  /// Stops active speech playback immediately.
  Future<void> stop() async {
    _playbackToken++;
    _isStopping = true;
    try {
      await _flutterTts.stop();
    } catch (e) {
      _lastError = e.toString();
    } finally {
      _isStopping = false;
      _setSpeaking(false);
    }
  }

  void _setSpeaking(bool speaking) {
    if (_isDisposed || _isSpeaking == speaking) return;
    _isSpeaking = speaking;
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _isSpeaking = false;
    try {
      final Future<dynamic> stopFuture = _flutterTts.stop();
      stopFuture.then<void>((_) {}, onError: (Object _) {});
    } catch (_) {
      // Ignore missing TTS plugin during headless tests or disposal.
    }
    super.dispose();
  }
}
