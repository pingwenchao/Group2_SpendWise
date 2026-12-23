import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../data/local/prefs_service.dart';
import '../data/remote/cloud_sync_backend.dart';
import '../data/repositories/spendwise_repository.dart';
import '../models/user_profile.dart';

/// SpendWise Pro incremental Cloud Backup & Sync state manager.
///
/// Tracks network availability via `connectivity_plus`, isolates sync cursors
/// per user via [PrefsService], and advances `lastSyncedAt` strictly using
/// `maxUpdatedAt` across synced deltas (never `DateTime.now()`) to prevent
/// clock-skew tombstone loss.
class SyncViewModel extends ChangeNotifier {
  final SpendWiseRepository _repository;
  final CloudSyncBackend _backend;
  final PrefsService _prefsService;
  final Connectivity _connectivity;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  bool _isOnline = true;
  bool _isSyncing = false;
  bool _isDisposed = false;
  int _lastSyncedAtMs = 0;
  int _lastSyncedDisplayMs = 0;
  String? _boundUid;
  String? _statusMessage;
  String? _errorMessage;

  SyncViewModel({
    required this._repository,
    required this._backend,
    required this._prefsService,
    Connectivity? connectivity,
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
          final online = _hasConnection(results);
          if (online != _isOnline) {
            _isOnline = online;
            _safeNotify();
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

  Future<bool> syncNow({required UserProfile user}) async {
    if (_isSyncing) return false;

    _statusMessage = null;
    _errorMessage = null;

    if (!user.isPro) {
      _errorMessage = 'Cloud Backup & Sync is a SpendWise Pro feature.';
      _safeNotify();
      return false;
    }

    await _refreshConnectivity();
    if (_isDisposed) return false;

    if (!_isOnline) {
      _errorMessage =
          'Offline mode: your changes are saved locally and will sync when online.';
      _safeNotify();
      return false;
    }

    _isSyncing = true;
    _boundUid = user.uid;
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
        includeThumbnails: user.syncReceiptThumbnails,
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
      _statusMessage = totalChanges == 0
          ? 'Already up to date.'
          : 'Synced $totalChanges ${totalChanges == 1 ? 'change' : 'changes'}.';
      return true;
    } catch (e) {
      if (!_isDisposed) {
        _errorMessage = _cleanError(e);
      }
      return false;
    } finally {
      _isSyncing = false;
      _safeNotify();
    }
  }

  Future<void> autoSyncOnLogin(UserProfile user) async {
    await bindUser(user);
    if (_isDisposed) return;

    await _refreshConnectivity();
    if (_isDisposed) return;

    if (user.isPro && _isOnline && !_isSyncing) {
      await syncNow(user: user);
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    unawaited(_connectivitySub?.cancel());
    super.dispose();
  }
}
