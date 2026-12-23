import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import '../data/local/prefs_service.dart';
import '../models/currency_config.dart';

/// Offline-first currency exchange rate manager using MYR as the internal
/// pivot currency. Fetches live rates from `open.er-api.com` when online,
/// caches them in [PrefsService], and seamlessly falls back to built-in
/// reference rates when offline or during headless tests.
class ExchangeRateService {
  static const String _ratesEndpoint = 'https://open.er-api.com/v6/latest/MYR';
  static const Duration _timeout = Duration(seconds: 8);

  final PrefsService? _prefsService;
  final Future<Map<String, double>?> Function()? _remoteFetcher;

  /// Rate map storing "units of currency per 1 MYR".
  final Map<String, double> _ratesFromMyr = {
    for (final c in CurrencyCatalog.supported) c.code: c.fallbackRateFromMyr,
  };
  bool _hasLiveRates = false;
  int _lastUpdatedAtMs = 0;

  ExchangeRateService({
    this._prefsService,
    this._remoteFetcher,
  });

  bool get hasLiveRates => _hasLiveRates;
  int get lastUpdatedAtMs => _lastUpdatedAtMs;

  /// Restores cached rates from [PrefsService], if available.
  Future<void> loadCachedRates() async {
    final prefs = _prefsService;
    if (prefs == null) return;
    try {
      final rawJson = await prefs.getCachedFxRatesJson();
      final updatedAt = await prefs.getCachedFxRatesUpdatedAt();
      if (rawJson == null || rawJson.trim().isEmpty) return;

      final decoded = jsonDecode(rawJson);
      if (decoded is! Map) return;
      _applyRates(decoded);
      _hasLiveRates = true;
      _lastUpdatedAtMs = updatedAt;
    } catch (_) {
      // Keep built-in fallback rates if cache is corrupt.
    }
  }

  /// Refreshes live exchange rates from the remote endpoint (or injected
  /// [_remoteFetcher]) and caches them on success.
  ///
  /// Returns `true` when fresh rates were applied, or `false` when offline /
  /// unavailable (built-in or previously cached rates remain active).
  Future<bool> refreshRates() async {
    try {
      final Map<String, double>? fetched = _remoteFetcher != null
          ? await _remoteFetcher()
          : await _fetchFromOpenErApi();
      if (fetched == null || fetched.isEmpty) return false;

      final applied = _applyRates(fetched);
      if (applied == 0) return false;

      _hasLiveRates = true;
      _lastUpdatedAtMs = DateTime.now().millisecondsSinceEpoch;

      final prefs = _prefsService;
      if (prefs != null) {
        await prefs.setCachedFxRatesJson(jsonEncode(_ratesFromMyr));
        await prefs.setCachedFxRatesUpdatedAt(_lastUpdatedAtMs);
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Returns how many units of [toCode] equal 1 unit of [fromCode].
  double rateBetween(String fromCode, String toCode) {
    final from = CurrencyCatalog.normalizeCode(fromCode);
    final to = CurrencyCatalog.normalizeCode(toCode);
    if (from == to) return 1.0;

    final fromRate = _ratesFromMyr[from] ?? 1.0;
    final toRate = _ratesFromMyr[to] ?? 1.0;
    if (fromRate <= 0 || !fromRate.isFinite || !toRate.isFinite) return 1.0;
    return toRate / fromRate;
  }

  /// Converts [amount] from [from] currency to [to] currency, rounded to the
  /// target currency's decimal precision (0 for JPY, 2 for all others).
  double convert(
    double amount, {
    required String from,
    required String to,
    double? customRate,
  }) {
    if (!amount.isFinite || amount == 0) return 0.0;
    final fromNorm = CurrencyCatalog.normalizeCode(from);
    final toNorm = CurrencyCatalog.normalizeCode(to);
    final targetDecimals = CurrencyCatalog.byCode(toNorm).decimals;

    final effectiveRate = (customRate != null &&
            customRate.isFinite &&
            customRate > 0)
        ? customRate
        : (fromNorm == toNorm ? 1.0 : rateBetween(fromNorm, toNorm));

    final raw = amount * effectiveRate;
    final factor = math.pow(10, targetDecimals).toDouble();
    return (raw * factor).round() / factor;
  }

  int _applyRates(Map<dynamic, dynamic> rawMap) {
    int applied = 0;
    _ratesFromMyr['MYR'] = 1.0;
    for (final c in CurrencyCatalog.supported) {
      if (c.code == 'MYR') continue;
      final dynamic raw = rawMap[c.code];
      final double? parsed =
          raw is num ? raw.toDouble() : double.tryParse(raw?.toString() ?? '');
      if (parsed != null && parsed.isFinite && parsed > 0) {
        _ratesFromMyr[c.code] = parsed;
        applied++;
      }
    }
    return applied;
  }

  Future<Map<String, double>?> _fetchFromOpenErApi() async {
    final client = HttpClient()..connectionTimeout = _timeout;
    try {
      final request =
          await client.getUrl(Uri.parse(_ratesEndpoint)).timeout(_timeout);
      final response = await request.close().timeout(_timeout);
      if (response.statusCode != HttpStatus.ok) return null;

      final body = await response.transform(utf8.decoder).join().timeout(
            _timeout,
          );
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) return null;
      final rates = decoded['rates'];
      if (rates is! Map) return null;

      final out = <String, double>{'MYR': 1.0};
      for (final c in CurrencyCatalog.supported) {
        if (c.code == 'MYR') continue;
        final dynamic v = rates[c.code];
        final double? parsed =
            v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '');
        if (parsed != null && parsed.isFinite && parsed > 0) {
          out[c.code] = parsed;
        }
      }
      return out;
    } finally {
      client.close(force: true);
    }
  }
}
