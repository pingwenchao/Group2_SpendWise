import 'package:flutter/material.dart';

import '../data/local/prefs_service.dart';
import '../models/currency_config.dart';
import '../models/user_profile.dart';
import '../services/exchange_rate_service.dart';
import '../utils/formatters.dart';

/// Manages app-wide locale (`null` = Follow System, `'en'`, `'zh'`),
/// base/display currency (`MYR` default + 7 currencies), and FX rates.
class SettingsViewModel extends ChangeNotifier {
  final PrefsService _prefsService;
  final ExchangeRateService _exchangeRateService;

  String? _localeCode;
  String _currencyCode = CurrencyCatalog.defaultCode;
  bool _autoSyncGroupShares = false;
  bool _isRefreshingRates = false;
  bool _isDisposed = false;
  bool _userOverrodeLocale = false;
  bool _userOverrodeCurrency = false;
  String? _lastSyncedUid;

  SettingsViewModel({
    PrefsService? prefsService,
    ExchangeRateService? exchangeRateService,
  })  : _prefsService = prefsService ?? PrefsService(),
        _exchangeRateService = exchangeRateService ??
            ExchangeRateService(prefsService: prefsService ?? PrefsService());

  String? get localeCode => _localeCode;
  Locale? get locale => _localeCode == null ? null : Locale(_localeCode!);
  String get currencyCode => _currencyCode;
  bool get autoSyncGroupShares => _autoSyncGroupShares;
  CurrencyConfig get currencyConfig => CurrencyCatalog.byCode(_currencyCode);
  ExchangeRateService get exchangeRateService => _exchangeRateService;
  bool get isRefreshingRates => _isRefreshingRates;
  bool get hasLiveRates => _exchangeRateService.hasLiveRates;
  int get ratesUpdatedAtMs => _exchangeRateService.lastUpdatedAtMs;

  void _safeNotify() {
    if (!_isDisposed) notifyListeners();
  }

  Future<void> load() async {
    await _exchangeRateService.loadCachedRates();
    final savedLocale = await _prefsService.getLocaleCode();
    final savedCurrency = await _prefsService.getCurrencyCode();

    bool changed = false;
    if (!_userOverrodeLocale && savedLocale != null) {
      final normalized = UserProfile.normalizeLocaleCode(savedLocale);
      if (normalized != _localeCode) {
        _localeCode = normalized;
        changed = true;
      }
    }
    if (!_userOverrodeCurrency && savedCurrency != null) {
      final normalized = CurrencyCatalog.normalizeCode(savedCurrency);
      if (normalized != _currencyCode) {
        _currencyCode = normalized;
        SpendWiseFormatters.activeCurrencyCode = _currencyCode;
        changed = true;
      }
    } else {
      SpendWiseFormatters.activeCurrencyCode = _currencyCode;
    }

    if (changed) _safeNotify();
  }

  Future<void> setLocaleCode(String? code) async {
    final normalized = UserProfile.normalizeLocaleCode(code);
    _userOverrodeLocale = true;
    if (_localeCode != normalized) {
      _localeCode = normalized;
      _safeNotify();
    }
    await _prefsService.setLocaleCode(normalized);
  }

  Future<void> setCurrencyCode(String code) async {
    final normalized = CurrencyCatalog.normalizeCode(code);
    _userOverrodeCurrency = true;
    SpendWiseFormatters.activeCurrencyCode = normalized;
    if (_currencyCode != normalized) {
      _currencyCode = normalized;
      _safeNotify();
    }
    await _prefsService.setCurrencyCode(normalized);
  }

  /// Applies persisted/cloud profile preferences when signing in or reconciling.
  Future<void> syncFromUserProfile(UserProfile profile) async {
    bool changed = false;
    final profileCurrency = CurrencyCatalog.normalizeCode(profile.currencyCode);
    if (profileCurrency != _currencyCode) {
      _currencyCode = profileCurrency;
      SpendWiseFormatters.activeCurrencyCode = profileCurrency;
      await _prefsService.setCurrencyCode(profileCurrency);
      changed = true;
    } else {
      SpendWiseFormatters.activeCurrencyCode = _currencyCode;
    }

    final switchingAccounts =
        _lastSyncedUid != null && _lastSyncedUid != profile.uid;
    final normLocale = UserProfile.normalizeLocaleCode(profile.localeCode);
    if (normLocale != null && normLocale != _localeCode) {
      _localeCode = normLocale;
      await _prefsService.setLocaleCode(normLocale);
      changed = true;
    } else if (normLocale == null &&
        _localeCode != null &&
        (switchingAccounts || !_userOverrodeLocale)) {
      _localeCode = null;
      await _prefsService.setLocaleCode(null);
      changed = true;
    }
    _lastSyncedUid = profile.uid;

    final nextAutoSyncGroup =
        await _prefsService.getAutoSyncGroupShares(profile.uid);
    if (nextAutoSyncGroup != _autoSyncGroupShares) {
      _autoSyncGroupShares = nextAutoSyncGroup;
      changed = true;
    }

    if (changed) _safeNotify();
  }

  Future<void> setAutoSyncGroupShares(String uid, bool enabled) async {
    if (_autoSyncGroupShares != enabled) {
      _autoSyncGroupShares = enabled;
      _safeNotify();
    }
    await _prefsService.setAutoSyncGroupShares(uid, enabled);
  }

  Future<bool> refreshExchangeRates() async {
    if (_isRefreshingRates) return false;
    _isRefreshingRates = true;
    _safeNotify();
    try {
      return await _exchangeRateService.refreshRates();
    } finally {
      _isRefreshingRates = false;
      _safeNotify();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
