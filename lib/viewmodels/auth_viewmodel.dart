import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/remote/auth_service.dart';
import '../data/remote/cloud_sync_backend.dart';
import '../data/repositories/spendwise_repository.dart';
import '../models/currency_config.dart';
import '../models/user_profile.dart';

/// Authentication and account preference state manager.
///
/// Subscribes to [AuthService.authStateChanges], automatically seeds default
/// categories on login, merges auth session updates with persisted local
/// [UserProfile] preferences (`planTier`, `syncReceiptThumbnails`), and
/// reconciles profile changes (`emailVerified`, `name`, `planTier`) with the
/// cloud backend without overwriting newer remote preferences during passive
/// login hydration.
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
  bool _authMutationInProgress = false;
  bool _isLocalDemoSession = false;
  bool _isDisposed = false;
  bool _lastCloudMirrorSucceeded = true;
  String? _lastCloudMirrorError;
  String? _errorMessage;

  AuthViewModel({
    required this._authService,
    required this._repository,
    this._syncBackend,
  }) {
    _authSub = _authService.authStateChanges.listen(
      _onAuthStateChanged,
      onError: (Object error) {
        debugPrint('SpendWise auth stream error: $error');
      },
    );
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
  PlanTier get planTier => _currentUser?.planTier ?? PlanTier.free;
  bool get isPro => _currentUser?.isPro ?? false;
  bool get isUltra => _currentUser?.isUltra ?? false;
  bool get isFirebaseBacked => _authService.isFirebaseBacked;
  bool get lastCloudMirrorSucceeded => _lastCloudMirrorSucceeded;
  String? get lastCloudMirrorError => _lastCloudMirrorError;
  String? get errorMessage => _errorMessage;

  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  int _nextProfileTimestamp(int previousUpdatedAt) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return now > previousUpdatedAt ? now : previousUpdatedAt + 1;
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
    } catch (e) {
      debugPrint('SpendWise bootstrap session error: $e');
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

  Future<bool> _mirrorProfileToCloud(UserProfile profile) async {
    final backend = _syncBackend;
    if (backend == null || _isLocalDemoSession) {
      _lastCloudMirrorSucceeded = true;
      _lastCloudMirrorError = null;
      return true;
    }
    try {
      await backend.pushUserProfile(profile);
      _lastCloudMirrorSucceeded = true;
      _lastCloudMirrorError = null;
      return true;
    } catch (e) {
      _lastCloudMirrorSucceeded = false;
      _lastCloudMirrorError = _cleanError(e);
      debugPrint('SpendWise cloud profile mirror failed: $e');
      return false;
    }
  }

  void _onAuthStateChanged(AuthSessionUser? session) {
    if (_isDisposed || _authMutationInProgress) return;
    if (session == null) {
      if (_isLocalDemoSession) return;
      _currentUser = null;
      _safeNotify();
      return;
    }
    _isLocalDemoSession = false;
    unawaited(_safeHydrateFromStream(session));
  }

  Future<void> _safeHydrateFromStream(AuthSessionUser session) async {
    try {
      await _hydrateSession(session);
    } catch (e) {
      debugPrint('SpendWise stream hydration failed: $e');
    }
  }

  /// Hydrates a local [UserProfile] without bumping `updatedAt` on passive
  /// logins so newer cloud preferences (`planTier`, `syncReceiptThumbnails`)
  /// are never accidentally overwritten by a fresh device login.
  Future<UserProfile?> _hydrateSession(AuthSessionUser session) async {
    await _repository.seedDefaultCategories(session.uid);
    final existing = await _repository.getUserProfile(session.uid);

    final resolvedName = session.name.trim().isNotEmpty
        ? session.name.trim()
        : (existing?.name.trim().isNotEmpty == true
            ? existing!.name.trim()
            : 'Student');
    final resolvedEmail = session.email.trim().isNotEmpty
        ? session.email.trim()
        : (existing?.email ?? '');

    final mergedVerified =
        session.emailVerified || (existing?.emailVerified ?? false);

    final bool profileFieldsChanged = existing != null &&
        (mergedVerified != existing.emailVerified ||
            resolvedName != existing.name);

    final int preservedUpdatedAt = existing == null
        ? 0
        : (profileFieldsChanged
            ? _nextProfileTimestamp(existing.updatedAt)
            : existing.updatedAt);

    final merged = UserProfile(
      uid: session.uid,
      name: resolvedName,
      email: resolvedEmail,
      planTier: existing?.planTier ?? PlanTier.free,
      emailVerified: mergedVerified,
      syncReceiptThumbnails: existing?.syncReceiptThumbnails ?? false,
      currencyCode: existing?.currencyCode ?? CurrencyCatalog.defaultCode,
      localeCode: existing?.localeCode,
      bio: existing?.bio,
      avatarPreset: existing?.avatarPreset,
      avatarBase64: existing?.avatarBase64,
      updatedAt: preservedUpdatedAt,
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
    _authMutationInProgress = true;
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
        final stamped = persisted.copyWith(
          updatedAt: _nextProfileTimestamp(persisted.updatedAt),
        );
        await _repository.upsertUserProfile(stamped);
        if (!_isDisposed) {
          _currentUser = stamped;
        }
        await _mirrorProfileToCloud(stamped);
      }
      return true;
    } catch (e) {
      if (!_isDisposed) {
        _errorMessage = _cleanError(e);
      }
      return false;
    } finally {
      _authMutationInProgress = false;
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
    _authMutationInProgress = true;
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
      _authMutationInProgress = false;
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
        currencyCode: existing?.currencyCode ?? CurrencyCatalog.defaultCode,
        localeCode: existing?.localeCode,
        bio: existing?.bio,
        avatarPreset: existing?.avatarPreset,
        avatarBase64: existing?.avatarBase64,
        updatedAt: existing?.updatedAt ?? 0,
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
    _authMutationInProgress = true;
    _safeNotify();

    try {
      final wasLocalDemo = _isLocalDemoSession;
      _isLocalDemoSession = false;
      if (!wasLocalDemo || _authService.currentUser != null) {
        await _authService.signOut();
      }
      if (!_isDisposed) {
        _currentUser = null;
        _lastCloudMirrorSucceeded = true;
        _lastCloudMirrorError = null;
      }
    } catch (e) {
      if (!_isDisposed) {
        _errorMessage = _cleanError(e);
      }
    } finally {
      _authMutationInProgress = false;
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
    _authMutationInProgress = true;
    _safeNotify();

    try {
      if (_isLocalDemoSession && _currentUser != null) {
        final updated = _currentUser!.copyWith(
          name: trimmed,
          updatedAt: _nextProfileTimestamp(_currentUser!.updatedAt),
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
      _authMutationInProgress = false;
      _isLoading = false;
      _safeNotify();
    }
  }

  /// Updates basic account details (display name, optional bio, and avatar)
  /// locally in SQLite and mirrors them to Firebase Auth / Cloud Firestore.
  Future<bool> updateProfileDetails({
    required String name,
    String? bio,
    String? avatarPreset,
    String? avatarBase64,
    bool clearBio = false,
    bool clearAvatarPreset = false,
    bool clearAvatarBase64 = false,
  }) async {
    final user = _currentUser;
    if (user == null) return false;
    final trimmedName = name.trim();
    if (trimmedName.length < 2) {
      _errorMessage = 'Display name must be at least 2 characters.';
      _safeNotify();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    _authMutationInProgress = true;
    _safeNotify();

    try {
      if (!_isLocalDemoSession && trimmedName != user.name) {
        await _authService.updateDisplayName(trimmedName);
      }

      final trimmedBio = bio?.trim();
      final effectiveClearBio =
          clearBio || (bio != null && (trimmedBio == null || trimmedBio.isEmpty));

      final updated = user.copyWith(
        name: trimmedName,
        bio: effectiveClearBio ? null : trimmedBio,
        clearBio: effectiveClearBio,
        avatarPreset: avatarPreset,
        clearAvatarPreset: clearAvatarPreset,
        avatarBase64: avatarBase64,
        clearAvatarBase64: clearAvatarBase64,
        updatedAt: _nextProfileTimestamp(user.updatedAt),
      );
      await _repository.upsertUserProfile(updated);
      final persisted =
          await _repository.getUserProfile(updated.uid) ?? updated;
      if (!_isDisposed) {
        _currentUser = persisted;
      }
      await _mirrorProfileToCloud(persisted);
      return true;
    } catch (e) {
      if (!_isDisposed) {
        _errorMessage = _cleanError(e);
      }
      return false;
    } finally {
      _authMutationInProgress = false;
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
    _authMutationInProgress = true;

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
      _authMutationInProgress = false;
      if (!silent) {
        _isLoading = false;
        _safeNotify();
      }
    }
  }

  /// Reconciles local [UserProfile] with the cloud snapshot [remote] (or
  /// creates `users/{uid}` in Firestore when [remote] is `null`).
  Future<UserProfile?> reconcileWithCloud(UserProfile? remote) async {
    final user = _currentUser;
    if (user == null) return null;

    if (remote == null) {
      await _mirrorProfileToCloud(user);
      return user;
    }
    if (remote.uid != user.uid) return user;

    final effectiveVerified = user.emailVerified || remote.emailVerified;
    UserProfile resolved = user;

    if (remote.updatedAt > user.updatedAt) {
      final updated = user.copyWith(
        planTier: remote.planTier,
        syncReceiptThumbnails: remote.syncReceiptThumbnails,
        currencyCode: remote.currencyCode,
        localeCode: remote.localeCode,
        clearLocaleCode: remote.localeCode == null,
        bio: remote.bio,
        clearBio: remote.bio == null,
        avatarPreset: remote.avatarPreset,
        clearAvatarPreset: remote.avatarPreset == null,
        avatarBase64: remote.avatarBase64,
        clearAvatarBase64: remote.avatarBase64 == null,
        emailVerified: effectiveVerified,
        updatedAt: remote.updatedAt,
      );
      await _repository.upsertUserProfile(updated);
      resolved = await _repository.getUserProfile(user.uid) ?? updated;
      if (_isDisposed) return null;
      _currentUser = resolved;
      _safeNotify();
    } else if (effectiveVerified != user.emailVerified) {
      final updated = user.copyWith(
        emailVerified: true,
        updatedAt: _nextProfileTimestamp(user.updatedAt),
      );
      await _repository.upsertUserProfile(updated);
      resolved = await _repository.getUserProfile(user.uid) ?? updated;
      if (_isDisposed) return null;
      _currentUser = resolved;
      _safeNotify();
    }

    final needsCloudWrite = resolved.emailVerified != remote.emailVerified ||
        resolved.name != remote.name ||
        resolved.planTier != remote.planTier ||
        resolved.syncReceiptThumbnails != remote.syncReceiptThumbnails ||
        resolved.currencyCode != remote.currencyCode ||
        resolved.localeCode != remote.localeCode ||
        resolved.bio != remote.bio ||
        resolved.avatarPreset != remote.avatarPreset ||
        resolved.avatarBase64 != remote.avatarBase64;
    if (needsCloudWrite) {
      await _mirrorProfileToCloud(resolved);
    }

    return resolved;
  }

  /// Backward-compatible wrapper delegating to [reconcileWithCloud].
  Future<UserProfile?> applyRemoteProfilePreferences(UserProfile remote) =>
      reconcileWithCloud(remote);

  Future<void> setPlanTier(PlanTier tier) async {
    final user = _currentUser;
    if (user == null) return;

    final updated = user.copyWith(
      planTier: tier,
      updatedAt: _nextProfileTimestamp(user.updatedAt),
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
      updatedAt: _nextProfileTimestamp(user.updatedAt),
    );
    await _repository.upsertUserProfile(updated);
    final persisted = await _repository.getUserProfile(user.uid) ?? updated;
    if (_isDisposed) return;
    _currentUser = persisted;
    _safeNotify();
    unawaited(_mirrorProfileToCloud(persisted));
  }

  Future<void> setCurrencyCode(String code) async {
    final user = _currentUser;
    if (user == null) return;

    final updated = user.copyWith(
      currencyCode: code,
      updatedAt: _nextProfileTimestamp(user.updatedAt),
    );
    await _repository.upsertUserProfile(updated);
    final persisted = await _repository.getUserProfile(user.uid) ?? updated;
    if (_isDisposed) return;
    _currentUser = persisted;
    _safeNotify();
    unawaited(_mirrorProfileToCloud(persisted));
  }

  Future<void> setLocaleCode(String? code) async {
    final user = _currentUser;
    if (user == null) return;

    final normalized = UserProfile.normalizeLocaleCode(code);
    final updated = user.copyWith(
      localeCode: normalized,
      clearLocaleCode: normalized == null,
      updatedAt: _nextProfileTimestamp(user.updatedAt),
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
