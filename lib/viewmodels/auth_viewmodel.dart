import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/remote/auth_service.dart';
import '../data/remote/cloud_sync_backend.dart';
import '../data/repositories/spendwise_repository.dart';
import '../models/user_profile.dart';

/// Authentication and account preference state manager.
///
/// Subscribes to [AuthService.authStateChanges], automatically seeds default
/// categories on login, merges auth session updates with persisted local
/// [UserProfile] preferences (`planTier`, `syncReceiptThumbnails`), and
/// mirrors profile updates (`emailVerified`, `name`, `planTier`) to the cloud
/// backend when available.
class AuthViewModel extends ChangeNotifier {
  static const String localDemoUid = 'local_demo_student';
  static const String localDemoName = 'Demo Student';
  static const String localDemoEmail = 'demo@spendwise.local';

  final AuthService _authService;
  final SpendWiseRepository _repository;
  final CloudSyncBackend? _syncBackend;

  StreamSubscription<AuthSessionUser?>? _authSub;
  UserProfile? _currentUser;
  bool _isLoading = false;
  bool _isInitializing = false;
  bool _hadLocalProfileBeforeHydrate = false;
  bool _isLocalDemoSession = false;
  bool _isDisposed = false;
  String? _errorMessage;

  AuthViewModel({
    required this._authService,
    required this._repository,
    this._syncBackend,
  }) {
    _authSub = _authService.authStateChanges.listen(_onAuthStateChanged);
    final initial = _authService.currentUser;
    if (initial != null) {
      _isInitializing = true;
      unawaited(_bootstrapInitialSession(initial));
    }
  }

  UserProfile? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isLoading => _isLoading;
  bool get isInitializing => _isInitializing;
  bool get isPro => _currentUser?.isPro ?? false;
  bool get isFirebaseBacked => _authService.isFirebaseBacked;
  String? get errorMessage => _errorMessage;

  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  String _cleanError(Object error) {
    final raw = error.toString().trim();
    if (raw.startsWith('Exception: ')) {
      return raw.substring('Exception: '.length).trim();
    }
    return raw.isEmpty ? 'Something went wrong. Please try again.' : raw;
  }

  Future<void> _bootstrapInitialSession(AuthSessionUser initial) async {
    try {
      await _hydrateSession(initial);
    } catch (_) {
      // Ignore startup hydration errors so UI can proceed cleanly.
    } finally {
      _isInitializing = false;
      _safeNotify();
    }

    if (!_isDisposed &&
        _authService.isFirebaseBacked &&
        _currentUser != null &&
        !_currentUser!.emailVerified) {
      unawaited(reloadUser(silent: true));
    }
  }

  Future<void> _mirrorProfileToCloud(UserProfile profile) async {
    final backend = _syncBackend;
    if (backend == null || _isLocalDemoSession) return;
    try {
      await backend.pushUserProfile(profile);
    } catch (_) {
      // Offline or transient cloud failure must never block local UX.
    }
  }

  void _onAuthStateChanged(AuthSessionUser? session) {
    if (_isDisposed) return;
    if (session == null) {
      if (_isLocalDemoSession) return;
      _currentUser = null;
      _hadLocalProfileBeforeHydrate = false;
      _safeNotify();
      return;
    }
    _isLocalDemoSession = false;
    unawaited(_hydrateSession(session));
  }

  Future<UserProfile?> _hydrateSession(AuthSessionUser session) async {
    await _repository.seedDefaultCategories(session.uid);
    final existing = await _repository.getUserProfile(session.uid);
    _hadLocalProfileBeforeHydrate = existing != null;

    final resolvedName = session.name.trim().isNotEmpty
        ? session.name.trim()
        : (existing?.name.trim().isNotEmpty == true
            ? existing!.name.trim()
            : 'Student');
    final resolvedEmail = session.email.trim().isNotEmpty
        ? session.email.trim()
        : (existing?.email ?? '');

    final merged = UserProfile(
      uid: session.uid,
      name: resolvedName,
      email: resolvedEmail,
      planTier: existing?.planTier ?? PlanTier.free,
      emailVerified: session.emailVerified,
      syncReceiptThumbnails: existing?.syncReceiptThumbnails ?? false,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );

    await _repository.upsertUserProfile(merged);
    final persisted = await _repository.getUserProfile(session.uid) ?? merged;

    if (_isDisposed) return null;
    if (!_isLocalDemoSession &&
        _authService.currentUser != null &&
        _authService.currentUser!.uid != session.uid) {
      return null;
    }

    _currentUser = persisted;
    _safeNotify();
    return persisted;
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      _isLocalDemoSession = false;
      final session = await _authService.register(
        name: name.trim(),
        email: email.trim(),
        password: password,
      );
      final persisted = await _hydrateSession(session);
      if (persisted != null) {
        await _mirrorProfileToCloud(persisted);
      }
      return true;
    } catch (e) {
      if (!_isDisposed) {
        _errorMessage = _cleanError(e);
      }
      return false;
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      _isLocalDemoSession = false;
      final session = await _authService.signIn(
        email: email.trim(),
        password: password,
      );
      await _hydrateSession(session);
      return true;
    } catch (e) {
      if (!_isDisposed) {
        _errorMessage = _cleanError(e);
      }
      return false;
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<bool> signInAsLocalDemo() async {
    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      _isLocalDemoSession = true;
      await _repository.seedDefaultCategories(localDemoUid);
      final existing = await _repository.getUserProfile(localDemoUid);
      final profile = UserProfile(
        uid: localDemoUid,
        name: existing?.name.trim().isNotEmpty == true
            ? existing!.name.trim()
            : localDemoName,
        email: existing?.email.trim().isNotEmpty == true
            ? existing!.email.trim()
            : localDemoEmail,
        planTier: existing?.planTier ?? PlanTier.free,
        emailVerified: existing?.emailVerified ?? false,
        syncReceiptThumbnails: existing?.syncReceiptThumbnails ?? false,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );
      await _repository.upsertUserProfile(profile);
      final persisted =
          await _repository.getUserProfile(localDemoUid) ?? profile;
      if (_isDisposed) return true;
      _currentUser = persisted;
      return true;
    } catch (e) {
      _isLocalDemoSession = false;
      if (!_isDisposed) {
        _errorMessage = _cleanError(e);
      }
      return false;
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<void> signOut() async {
    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      final wasLocalDemo = _isLocalDemoSession;
      _isLocalDemoSession = false;
      _hadLocalProfileBeforeHydrate = false;
      if (!wasLocalDemo || _authService.currentUser != null) {
        await _authService.signOut();
      }
      if (!_isDisposed) {
        _currentUser = null;
      }
    } catch (e) {
      if (!_isDisposed) {
        _errorMessage = _cleanError(e);
      }
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      await _authService.sendPasswordResetEmail(email.trim());
      return true;
    } catch (e) {
      if (!_isDisposed) {
        _errorMessage = _cleanError(e);
      }
      return false;
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<bool> updateDisplayName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      _errorMessage = 'Display name cannot be empty.';
      _safeNotify();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      if (_isLocalDemoSession && _currentUser != null) {
        final updated = _currentUser!.copyWith(
          name: trimmed,
          updatedAt: DateTime.now().millisecondsSinceEpoch,
        );
        await _repository.upsertUserProfile(updated);
        final persisted =
            await _repository.getUserProfile(updated.uid) ?? updated;
        if (!_isDisposed) {
          _currentUser = persisted;
        }
        return true;
      }

      final updatedSession = await _authService.updateDisplayName(trimmed);
      final persisted = await _hydrateSession(updatedSession);
      if (persisted != null) {
        await _mirrorProfileToCloud(persisted);
      }
      return true;
    } catch (e) {
      if (!_isDisposed) {
        _errorMessage = _cleanError(e);
      }
      return false;
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<bool> sendEmailVerification() async {
    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      await _authService.sendEmailVerification();
      return true;
    } catch (e) {
      if (!_isDisposed) {
        _errorMessage = _cleanError(e);
      }
      return false;
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<bool> reloadUser({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _errorMessage = null;
      _safeNotify();
    }

    try {
      if (_isLocalDemoSession && _currentUser != null) {
        final latest = await _repository.getUserProfile(_currentUser!.uid);
        if (!_isDisposed && latest != null) {
          _currentUser = latest;
          _safeNotify();
        }
        return true;
      }

      final refreshed = await _authService.reloadUser();
      if (refreshed == null) {
        if (!_isDisposed) {
          _currentUser = null;
          _safeNotify();
        }
        return false;
      }
      final persisted = await _hydrateSession(refreshed);
      if (persisted != null) {
        await _mirrorProfileToCloud(persisted);
      }
      return true;
    } catch (e) {
      if (!silent && !_isDisposed) {
        _errorMessage = _cleanError(e);
      }
      return false;
    } finally {
      if (!silent) {
        _isLoading = false;
        _safeNotify();
      }
    }
  }

  Future<UserProfile?> applyRemoteProfilePreferences(UserProfile remote) async {
    final user = _currentUser;
    if (user == null || user.uid != remote.uid) return user;

    final shouldApplyRemotePrefs =
        !_hadLocalProfileBeforeHydrate || remote.updatedAt > user.updatedAt;

    UserProfile resolved = user;
    if (shouldApplyRemotePrefs) {
      final updated = user.copyWith(
        planTier: remote.planTier,
        syncReceiptThumbnails: remote.syncReceiptThumbnails,
        updatedAt: remote.updatedAt > user.updatedAt
            ? remote.updatedAt
            : user.updatedAt,
      );
      await _repository.upsertUserProfile(updated);
      resolved = await _repository.getUserProfile(user.uid) ?? updated;
      if (_isDisposed) return null;
      _currentUser = resolved;
      _safeNotify();
    }

    final shouldMirrorBack = resolved.emailVerified != remote.emailVerified ||
        resolved.name != remote.name ||
        resolved.planTier != remote.planTier ||
        resolved.syncReceiptThumbnails != remote.syncReceiptThumbnails ||
        resolved.updatedAt > remote.updatedAt;
    if (shouldMirrorBack) {
      await _mirrorProfileToCloud(resolved);
    }

    return resolved;
  }

  Future<void> setPlanTier(PlanTier tier) async {
    final user = _currentUser;
    if (user == null) return;

    final updated = user.copyWith(
      planTier: tier,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );
    await _repository.upsertUserProfile(updated);
    final persisted = await _repository.getUserProfile(user.uid) ?? updated;
    if (_isDisposed) return;
    _currentUser = persisted;
    _safeNotify();
    unawaited(_mirrorProfileToCloud(persisted));
  }

  Future<void> setSyncReceiptThumbnails(bool enabled) async {
    final user = _currentUser;
    if (user == null) return;

    final updated = user.copyWith(
      syncReceiptThumbnails: enabled,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );
    await _repository.upsertUserProfile(updated);
    final persisted = await _repository.getUserProfile(user.uid) ?? updated;
    if (_isDisposed) return;
    _currentUser = persisted;
    _safeNotify();
    unawaited(_mirrorProfileToCloud(persisted));
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    _safeNotify();
  }

  @override
  void dispose() {
    _isDisposed = true;
    unawaited(_authSub?.cancel());
    super.dispose();
  }
}
