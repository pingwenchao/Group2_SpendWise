import 'package:shared_preferences/shared_preferences.dart';

/// SharedPreferences wrapper for app theme preference and per-user sync cursors.
class PrefsService {
  static const String darkModeKey = 'dark_mode';
  static const String localeCodeKey = 'locale_code';
  static const String currencyCodeKey = 'currency_code';
  static const String fxRatesJsonKey = 'fx_rates_json';
  static const String fxRatesUpdatedAtKey = 'fx_rates_updated_at';
  static const String geminiApiKeyKey = 'gemini_api_key';
  static const String _autoSyncGroupSharesPrefix = 'auto_sync_group_shares_';

  final SharedPreferences? _prefs;

  PrefsService({this._prefs});

  Future<SharedPreferences> _instance() async =>
      _prefs ?? await SharedPreferences.getInstance();

  static String _lastSyncedKey(String uid) => 'last_synced_$uid';

  static String _lastSyncedDisplayKey(String uid) => 'last_synced_display_$uid';

  Future<bool> isDarkMode() async {
    final prefs = await _instance();
    return prefs.getBool(darkModeKey) ?? false;
  }

  Future<void> setDarkMode(bool value) async {
    final prefs = await _instance();
    await prefs.setBool(darkModeKey, value);
  }

  Future<String?> getLocaleCode() async {
    final prefs = await _instance();
    final raw = prefs.getString(localeCodeKey)?.trim();
    return (raw == null || raw.isEmpty) ? null : raw;
  }

  Future<void> setLocaleCode(String? code) async {
    final prefs = await _instance();
    final trimmed = code?.trim() ?? '';
    if (trimmed.isEmpty) {
      await prefs.remove(localeCodeKey);
    } else {
      await prefs.setString(localeCodeKey, trimmed);
    }
  }

  Future<String?> getCurrencyCode() async {
    final prefs = await _instance();
    final raw = prefs.getString(currencyCodeKey)?.trim();
    return (raw == null || raw.isEmpty) ? null : raw;
  }

  Future<void> setCurrencyCode(String code) async {
    final prefs = await _instance();
    await prefs.setString(currencyCodeKey, code.trim().toUpperCase());
  }

  Future<String?> getCachedFxRatesJson() async {
    final prefs = await _instance();
    return prefs.getString(fxRatesJsonKey);
  }

  Future<void> setCachedFxRatesJson(String json) async {
    final prefs = await _instance();
    await prefs.setString(fxRatesJsonKey, json);
  }

  Future<int> getCachedFxRatesUpdatedAt() async {
    final prefs = await _instance();
    return prefs.getInt(fxRatesUpdatedAtKey) ?? 0;
  }

  Future<void> setCachedFxRatesUpdatedAt(int timestampMs) async {
    final prefs = await _instance();
    await prefs.setInt(fxRatesUpdatedAtKey, timestampMs);
  }

  Future<int> getLastSyncedAt(String uid) async {
    final prefs = await _instance();
    return prefs.getInt(_lastSyncedKey(uid)) ?? 0;
  }

  Future<void> setLastSyncedAt(String uid, int timestampMs) async {
    final prefs = await _instance();
    await prefs.setInt(_lastSyncedKey(uid), timestampMs);
  }

  Future<int> getLastSyncedDisplayAt(String uid) async {
    final prefs = await _instance();
    return prefs.getInt(_lastSyncedDisplayKey(uid)) ?? 0;
  }

  Future<void> setLastSyncedDisplayAt(String uid, int timestampMs) async {
    final prefs = await _instance();
    await prefs.setInt(_lastSyncedDisplayKey(uid), timestampMs);
  }

  static String _geminiApiKeyForUid(String? uid) {
    final trimmed = uid?.trim() ?? '';
    return trimmed.isEmpty ? geminiApiKeyKey : '${geminiApiKeyKey}_$trimmed';
  }

  Future<String?> getGeminiApiKey({String? uid}) async {
    final prefs = await _instance();
    final raw = prefs.getString(_geminiApiKeyForUid(uid))?.trim();
    return (raw == null || raw.isEmpty) ? null : raw;
  }

  Future<void> setGeminiApiKey(String? key, {String? uid}) async {
    final prefs = await _instance();
    final storageKey = _geminiApiKeyForUid(uid);
    final trimmed = key?.trim() ?? '';
    if (trimmed.isEmpty) {
      await prefs.remove(storageKey);
    } else {
      await prefs.setString(storageKey, trimmed);
    }
  }

  Future<int> getInt(String key, {int defaultValue = 0}) async {
    final prefs = await _instance();
    return prefs.getInt(key) ?? defaultValue;
  }

  Future<void> setInt(String key, int value) async {
    final prefs = await _instance();
    await prefs.setInt(key, value);
  }

  static String _autoSyncGroupSharesKey(String uid) =>
      '$_autoSyncGroupSharesPrefix${uid.trim()}';

  Future<bool> getAutoSyncGroupShares(String uid) async {
    final prefs = await _instance();
    return prefs.getBool(_autoSyncGroupSharesKey(uid)) ?? false;
  }

  Future<void> setAutoSyncGroupShares(String uid, bool enabled) async {
    final prefs = await _instance();
    await prefs.setBool(_autoSyncGroupSharesKey(uid), enabled);
  }
}
