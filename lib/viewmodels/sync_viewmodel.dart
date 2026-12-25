import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../data/local/prefs_service.dart';
import '../data/remote/cloud_sync_backend.dart';
import '../data/repositories/spendwise_repository.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/user_profile.dart';
import '../services/quota_service.dart';

/// SpendWise Pro incremental Cloud Backup & Sync state manager.
///
/// Tracks network availability via `connectivity_plus`, isolates sync cursors
/// per user via [PrefsService], debounces automatic background pushes after
/// local mutations (creates/edits/soft-deletes), and advances `lastSyncedAt`
/// strictly using `maxUpdatedAt` across synced deltas (never `DateTime.now()`).
class SyncViewModel extends ChangeNotifier {
  final SpendWiseRepository _repository;
  final CloudSyncBackend _backend;
  final PrefsService _prefsService;
  final Connectivity _connectivity;
  final Duration _autoSyncDebounce;
  final VoidCallback? _onRemoteChangesApplied;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  Timer? _autoSyncTimer;
  UserProfile? _lastKnownUser;
  UserProfile? _pendingAutoSyncUser;
  bool _isOnline = true;
  bool _isSyncing = false;
  bool _isDisposed = false;
  int _lastSyncedAtMs = 0;
  int _lastSyncedDisplayMs = 0;
  String? _boundUid;
  String? _statusMessage;
  String? _errorMessage;
  int? _lastSyncChangeCount;
  String? _syncErrorCode;
  int? _lastBlockedFreeCount;

  SyncViewModel({
    required this._repository,
    required this._backend,
    required this._prefsService,
    Connectivity? connectivity,
    this._autoSyncDebounce = const Duration(milliseconds: 600),
    this._onRemoteChangesApplied,
  }) : _connectivity = connectivity ?? Connectivity() {
    _initConnectivity();
  }

  bool get isOnline => _isOnline;
  bool get isSyncing => _isSyncing;
  bool get isFirebaseBacked => _backend.isFirebaseBacked;
  int get lastSyncedAtMs => _lastSyncedAtMs;
  int get lastSyncedDisplayMs => _lastSyncedDisplayMs;
  String? get statusMessage => _statusMessage;
  String? get errorMessage => _errorMessage;

  String get formattedLastSynced {
    final displayMs =
        _lastSyncedDisplayMs > 0 ? _lastSyncedDisplayMs : _lastSyncedAtMs;
    if (displayMs <= 0) {
      return 'Never synced';
    }
    final dt = DateTime.fromMillisecondsSinceEpoch(displayMs);
    return DateFormat('dd MMM yyyy, HH:mm').format(dt);
  }

  String localizedLastSynced(AppLocalizations l10n, String localeCode) {
    final displayMs =
        _lastSyncedDisplayMs > 0 ? _lastSyncedDisplayMs : _lastSyncedAtMs;
    if (displayMs <= 0) {
      return l10n.syncNever;
    }
    final dt = DateTime.fromMillisecondsSinceEpoch(displayMs);
    if (localeCode.toLowerCase().startsWith('zh')) {
      final hh = dt.hour.toString().padLeft(2, '0');
      final mm = dt.minute.toString().padLeft(2, '0');
      return '${dt.year}年${dt.month}月${dt.day}日 $hh:$mm';
    }
    return DateFormat('dd MMM yyyy, HH:mm').format(dt);
  }

  String? localizedStatusMessage(AppLocalizations l10n) {
    final count = _lastSyncChangeCount;
    if (count == null) return _statusMessage;
    return count == 0 ? l10n.syncUpToDate : l10n.syncChangedCount(count);
  }

  String? localizedErrorMessage(AppLocalizations l10n) {
    return switch (_syncErrorCode) {
      'quota' => l10n.syncFreeQuotaReached(
          _lastBlockedFreeCount ?? 0,
          QuotaService.freeMaxCloudSyncTransactions,
        ),
      'offline' => l10n.syncOffline,
      'timeout' => l10n.syncTimeout,
      'generic' => l10n.syncFailed,
      _ => _errorMessage,
    };
  }

  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  bool _hasConnection(List<ConnectivityResult> results) =>
      results.any((r) => r != ConnectivityResult.none);

  String _cleanError(Object error) {
    if (error is TimeoutException) {
      return 'Sync timed out. Your data is safely saved on this device — check your connection and try again.';
    }
    final raw = error.toString().trim();
    if (raw.startsWith('Exception: ')) {
      return raw.substring('Exception: '.length).trim();
    }
    return raw.isEmpty ? 'Cloud sync failed. Please try again.' : raw;
  }

  void _initConnectivity() {
    try {
      _connectivitySub = _connectivity.onConnectivityChanged.listen(
        (results) {
          final wasOnline = _isOnline;
          final online = _hasConnection(results);
          if (online != _isOnline) {
            _isOnline = online;
            _safeNotify();
          }
          if (!wasOnline &&
              online &&
              _lastKnownUser != null &&
              _boundUid == _lastKnownUser!.uid) {
            scheduleAutoSync(_lastKnownUser);
          }
        },
        onError: (_) {},
      );
      unawaited(_refreshConnectivity());
    } catch (_) {
      // Fallback gracefully in headless test environments without platform plugins.
    }
  }

  Future<void> _refreshConnectivity() async {
    try {
      final results = await _connectivity.checkConnectivity();
      if (_isDisposed) return;
      final online = _hasConnection(results);
      if (online != _isOnline) {
        _isOnline = online;
        _safeNotify();
      }
    } catch (_) {
      // Preserve current connectivity state when plugin channel is unavailable.
    }
  }

  Future<void> bindUser(UserProfile? user) async {
    _statusMessage = null;
    _errorMessage = null;
    _lastSyncChangeCount = null;
    _syncErrorCode = null;
    _lastBlockedFreeCount = null;
    _autoSyncTimer?.cancel();
    _autoSyncTimer = null;
    _pendingAutoSyncUser = null;
    _lastKnownUser = user;

    if (user == null) {
      _boundUid = null;
      _lastSyncedAtMs = 0;
      _lastSyncedDisplayMs = 0;
      _safeNotify();
      return;
    }

    _boundUid = user.uid;
    final savedCursor = await _prefsService.getLastSyncedAt(user.uid);
    final savedDisplay = await _prefsService.getLastSyncedDisplayAt(user.uid);
    if (_isDisposed || _boundUid != user.uid) return;
    _lastSyncedAtMs = savedCursor;
    _lastSyncedDisplayMs = savedDisplay;
    _safeNotify();
  }

  /// Schedules a debounced silent sync so local creates, edits, and soft
  /// deletes propagate automatically to Cloud Firestore (subject to tier quota).
  void scheduleAutoSync(UserProfile? user) {
    if (_isDisposed || user == null) return;
    _lastKnownUser = user;
    _autoSyncTimer?.cancel();
    _autoSyncTimer = Timer(
      _autoSyncDebounce,
      () => unawaited(_runAutoSync(user)),
    );
  }

  /// Immediately flushes any pending debounced sync (e.g. when app goes to
  /// background) so recent deletions reach Firestore promptly.
  void flushPendingAutoSync() {
    if (_autoSyncTimer?.isActive == true) {
      _autoSyncTimer?.cancel();
      _autoSyncTimer = null;
      final user = _lastKnownUser;
      if (user != null) {
        unawaited(_runAutoSync(user));
      }
    }
  }

  Future<void> _runAutoSync(UserProfile user) async {
    if (_isDisposed || _boundUid != user.uid) return;
    if (_isSyncing) {
      // Queue instead of dropping so back-to-back deletes always push.
      _pendingAutoSyncUser = user;
      return;
    }
    await syncNow(user: user, silent: true);
  }

  Future<UserProfile?> fetchRemoteUserProfile(String uid) async {
    await _refreshConnectivity();
    if (_isDisposed || !_isOnline) return null;
    try {
      return await _backend.pullUserProfile(uid);
    } catch (_) {
      return null;
    }
  }

  Future<void> resetSyncCursor(String uid) async {
    await _prefsService.setLastSyncedAt(uid, 0);
    if (_isDisposed) return;
    if (_boundUid == uid) {
      _lastSyncedAtMs = 0;
      _safeNotify();
    }
  }

  Future<bool> syncNow({
    required UserProfile user,
    bool silent = false,
    bool bypassFreeQuota = false,
  }) async {
    if (_isSyncing) return false;

    _autoSyncTimer?.cancel();
    _autoSyncTimer = null;

    if (!silent) {
      _statusMessage = null;
      _errorMessage = null;
      _lastSyncChangeCount = null;
      _syncErrorCode = null;
      _lastBlockedFreeCount = null;
    }

    if (!user.isPro && !bypassFreeQuota) {
      final activeTxCount = (await _repository.getTransactions(user.uid)).length;
      if (activeTxCount > QuotaService.freeMaxCloudSyncTransactions) {
        _statusMessage = null;
        _lastSyncChangeCount = null;
        _syncErrorCode = 'quota';
        _lastBlockedFreeCount = activeTxCount;
        _errorMessage =
            'Free cloud sync supports up to ${QuotaService.freeMaxCloudSyncTransactions} active transactions (currently $activeTxCount/${QuotaService.freeMaxCloudSyncTransactions}). Upgrade to Pro for unlimited cloud sync.';
        _safeNotify();
        return false;
      }
    }

    await _refreshConnectivity();
    if (_isDisposed) return false;

    if (!_isOnline) {
      if (!silent) {
        _syncErrorCode = 'offline';
        _errorMessage =
            'Offline mode: your changes are saved locally and will sync when online.';
        _safeNotify();
      }
      return false;
    }

    _isSyncing = true;
    _boundUid = user.uid;
    _lastKnownUser = user;
    _safeNotify();

    try {
      final since = await _prefsService.getLastSyncedAt(user.uid);
      final localDelta = await _repository.getModifiedSince(
        uid: user.uid,
        sinceMs: since,
      );
      await _backend.pushChanges(
        user: user,
        bundle: localDelta,
        includeThumbnails: user.isPro && user.syncReceiptThumbnails,
      );
      await _repository.markSynced(uid: user.uid, bundle: localDelta);

      final remoteDelta = await _backend.pullChanges(
        uid: user.uid,
        sinceMs: since,
      );
      final appliedCount = await _repository.mergeRemoteChanges(
        uid: user.uid,
        bundle: remoteDelta,
      );

      if (appliedCount > 0) {
        _onRemoteChangesApplied?.call();
      }

      // Strictly advance cursor via maxUpdatedAt across deltas (never DateTime.now()).
      int nextSync = since;
      nextSync = localDelta.maxUpdatedAt(nextSync);
      nextSync = remoteDelta.maxUpdatedAt(nextSync);
      await _prefsService.setLastSyncedAt(user.uid, nextSync);

      // Track last successful sync wall-clock time separately for UI display.
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      await _prefsService.setLastSyncedDisplayAt(user.uid, nowMs);

      if (_isDisposed) return true;
      _lastSyncedAtMs = nextSync;
      _lastSyncedDisplayMs = nowMs;
      final totalChanges = localDelta.totalCount + appliedCount;
      if (!silent || totalChanges > 0) {
        _lastSyncChangeCount = totalChanges;
        _statusMessage = totalChanges == 0
            ? 'Already up to date.'
            : 'Synced $totalChanges ${totalChanges == 1 ? 'change' : 'changes'}.';
      }
      _errorMessage = null;
      _syncErrorCode = null;
      _lastBlockedFreeCount = null;
      return true;
    } catch (e) {
      debugPrint('SpendWise sync failed (silent=$silent): $e');
      if (!_isDisposed) {
        _statusMessage = null;
        _lastSyncChangeCount = null;
        _syncErrorCode = e is TimeoutException ? 'timeout' : null;
        _errorMessage = _cleanError(e);
      }
      return false;
    } finally {
      _isSyncing = false;
      final queued = _pendingAutoSyncUser;
      _pendingAutoSyncUser = null;
      _safeNotify();
      if (queued != null && !_isDisposed && queued.uid == _boundUid) {
        unawaited(_runAutoSync(queued));
      }
    }
  }

  Future<void> autoSyncOnLogin(UserProfile user) async {
    await bindUser(user);
    if (_isDisposed) return;

    await _refreshConnectivity();
    if (_isDisposed) return;

    if (_isOnline && !_isSyncing) {
      await syncNow(user: user);
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _autoSyncTimer?.cancel();
    _autoSyncTimer = null;
    unawaited(_connectivitySub?.cancel());
    super.dispose();
  }
}
