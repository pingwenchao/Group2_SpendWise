import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Accessible Text-to-Speech monthly summary narrator built on `flutter_tts`
/// (Week 11 pattern).
///
/// Every platform plugin call is guarded with `try/catch` so headless CI runs,
/// widget tests, and emulators without a TTS engine never throw
/// `MissingPluginException` or crash the app.
class TtsSummaryService extends ChangeNotifier {
  final FlutterTts _flutterTts;

  bool _isInitialized = false;
  bool _isSpeaking = false;
  bool _isDisposed = false;
  String? _lastError;

  TtsSummaryService({FlutterTts? flutterTts})
      : _flutterTts = flutterTts ?? FlutterTts();

  bool get isSpeaking => _isSpeaking;

  String? get lastError => _lastError;

  /// Builds a concise, natural English spoken summary of a monthly financial
  /// snapshot for accessibility playback on the Dashboard.
  static String buildMonthlySummaryScript({
    required String monthLabel,
    required double totalIncome,
    required double totalExpense,
    required double netBalance,
    required String budgetStatusText,
  }) {
    final String cleanMonth =
        monthLabel.trim().isEmpty ? 'this month' : monthLabel.trim();
    final String incomeText = _formatSpokenAmount(totalIncome);
    final String expenseText = _formatSpokenAmount(totalExpense);
    final String balanceText = netBalance < 0
        ? 'minus ${_formatSpokenAmount(netBalance)}'
        : _formatSpokenAmount(netBalance);
    final String cleanStatus = budgetStatusText.trim().isEmpty
        ? 'On Track'
        : budgetStatusText.trim();

    return 'In $cleanMonth, your total income is $incomeText ringgit, '
        'expenses are $expenseText ringgit, leaving a net balance of '
        '$balanceText ringgit. Your budget status is $cleanStatus.';
  }

  static String _formatSpokenAmount(double amount) {
    final double rounded = (amount.abs() * 100).round() / 100;
    if (rounded == rounded.truncateToDouble()) {
      return rounded.toInt().toString();
    }
    return rounded.toStringAsFixed(2);
  }

  /// Configures speech rate (`0.5`), pitch (`1.0`), preferred language
  /// (`en-US`), and playback lifecycle handlers.
  Future<void> init() async {
    if (_isInitialized || _isDisposed) return;

    try {
      await _flutterTts.setLanguage('en-US');
      await _flutterTts.setSpeechRate(0.5);
      await _flutterTts.setPitch(1.0);

      _flutterTts.setStartHandler(() => _setSpeaking(true));
      _flutterTts.setCompletionHandler(() => _setSpeaking(false));
      _flutterTts.setCancelHandler(() => _setSpeaking(false));
      _flutterTts.setErrorHandler((dynamic message) {
        _lastError = message?.toString();
        _setSpeaking(false);
      });

      _isInitialized = true;
    } catch (e) {
      _lastError = e.toString();
      _setSpeaking(false);
    }
  }

  /// Stops any active narration and speaks [text]. Safe in test/headless
  /// environments where no native TTS engine is attached.
  Future<void> speakSummary(String text) async {
    if (_isDisposed) return;
    final String trimmed = text.trim();
    if (trimmed.isEmpty) return;

    await init();
    await stop();

    try {
      _setSpeaking(true);
      final dynamic result = await _flutterTts.speak(trimmed);
      if (result == 0) {
        _setSpeaking(false);
      }
    } catch (e) {
      _lastError = e.toString();
      _setSpeaking(false);
    }
  }

  /// Stops active speech playback immediately.
  Future<void> stop() async {
    try {
      await _flutterTts.stop();
    } catch (e) {
      _lastError = e.toString();
    } finally {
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
