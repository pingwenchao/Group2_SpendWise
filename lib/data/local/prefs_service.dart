import 'package:shared_preferences/shared_preferences.dart';

/// SharedPreferences wrapper for app theme preference and per-user sync cursors.
class PrefsService {
  static const String darkModeKey = 'dark_mode';

  final SharedPreferences? _prefs;

  PrefsService({this._prefs});

  Future<SharedPreferences> _instance() async =>
      _prefs ?? await SharedPreferences.getInstance();

  static String _lastSyncedKey(String uid) => 'last_synced_$uid';

  Future<bool> isDarkMode() async {
    final prefs = await _instance();
    return prefs.getBool(darkModeKey) ?? false;
  }

  Future<void> setDarkMode(bool value) async {
    final prefs = await _instance();
    await prefs.setBool(darkModeKey, value);
  }

  Future<int> getLastSyncedAt(String uid) async {
    final prefs = await _instance();
    return prefs.getInt(_lastSyncedKey(uid)) ?? 0;
  }

  Future<void> setLastSyncedAt(String uid, int timestampMs) async {
    final prefs = await _instance();
    await prefs.setInt(_lastSyncedKey(uid), timestampMs);
  }
}
