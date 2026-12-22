import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

/// Holds the Light/Dark preference and saves it on the device.
///
/// Until the user picks a mode, the app follows the phone's system setting.
class ThemeViewModel extends ChangeNotifier {
  static const String _darkModeKey = 'dark_mode';

  /// `null` means the user has not chosen yet, so follow the system.
  bool? _userChoice;

  ThemeMode get themeMode => switch (_userChoice) {
        null => ThemeMode.system,
        true => ThemeMode.dark,
        false => ThemeMode.light,
      };

  /// What the user currently sees, including while following the system.
  bool get isDarkMode =>
      _userChoice ??
      PlatformDispatcher.instance.platformBrightness == Brightness.dark;

  /// Reads the saved preference. Call once at app start.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getBool(_darkModeKey);
    // A choice made while loading is newer than the saved one, so keep it.
    if (saved == null || _userChoice != null) return;
    _userChoice = saved;
    notifyListeners();
  }

  Future<void> toggleTheme() => setDarkMode(!isDarkMode);

  Future<void> setDarkMode(bool enabled) async {
    if (_userChoice != enabled) {
      _userChoice = enabled;
      // Update the UI first; saving to disk must not delay the switch.
      notifyListeners();
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_darkModeKey, enabled);
  }
}
