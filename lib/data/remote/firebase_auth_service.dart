import 'package:firebase_auth/firebase_auth.dart';

import 'auth_service.dart';

/// Firebase Authentication implementation of [AuthService] following the
/// Week 9 full auth lifecycle (`userChanges()`, register + displayName +
/// reload, sign-in, sign-out, password reset, email verification, and reload).
class FirebaseAuthService implements AuthService {
  final FirebaseAuth _auth;

  FirebaseAuthService({FirebaseAuth? auth})
      : _auth = auth ?? FirebaseAuth.instance;

  @override
  bool get isFirebaseBacked => true;

  AuthSessionUser? _mapUser(User? user) {
    if (user == null) return null;
    final email = user.email ?? '';
    final rawName = user.displayName?.trim();
    final fallbackName =
        email.contains('@') ? email.split('@').first : 'Student';
    return AuthSessionUser(
      uid: user.uid,
      name: (rawName != null && rawName.isNotEmpty) ? rawName : fallbackName,
      email: email,
      emailVerified: user.emailVerified,
    );
  }

  /// Uses `userChanges()` instead of `authStateChanges()` so UI refreshes
  /// immediately after `updateDisplayName()` and `reload()`.
  @override
  Stream<AuthSessionUser?> get authStateChanges =>
      _auth.userChanges().map(_mapUser);

  @override
  AuthSessionUser? get currentUser => _mapUser(_auth.currentUser);

  @override
  Future<AuthSessionUser> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw Exception('Registration failed: no user session returned.');
      }

      final trimmedName = name.trim();
      if (trimmedName.isNotEmpty) {
        await user.updateDisplayName(trimmedName);
        await user.reload();
      }

      final refreshed = _auth.currentUser ?? user;
      final mapped = _mapUser(refreshed)!;
      return trimmedName.isNotEmpty ? mapped.copyWith(name: trimmedName) : mapped;
    } on FirebaseAuthException catch (e) {
      throw Exception(friendlyAuthError(e));
    }
  }

  @override
  Future<AuthSessionUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user ?? _auth.currentUser;
      if (user == null) {
        throw Exception('Sign in failed: no user session returned.');
      }
      return _mapUser(user)!;
    } on FirebaseAuthException catch (e) {
      throw Exception(friendlyAuthError(e));
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } on FirebaseAuthException catch (e) {
      throw Exception(friendlyAuthError(e));
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw Exception(friendlyAuthError(e));
    }
  }

  @override
  Future<AuthSessionUser> updateDisplayName(String name) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('No active user session. Please sign in again.');
    }
    try {
      final trimmed = name.trim();
      await user.updateDisplayName(trimmed);
      await user.reload();
      final refreshed = _auth.currentUser ?? user;
      final mapped = _mapUser(refreshed)!;
      return trimmed.isNotEmpty ? mapped.copyWith(name: trimmed) : mapped;
    } on FirebaseAuthException catch (e) {
      throw Exception(friendlyAuthError(e));
    }
  }

  @override
  Future<void> sendEmailVerification() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('No active user session. Please sign in again.');
    }
    try {
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw Exception(friendlyAuthError(e));
    }
  }

  @override
  Future<AuthSessionUser?> reloadUser() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    try {
      await user.reload();
      try {
        await _auth.currentUser?.getIdToken(true);
      } catch (_) {}
      return _mapUser(_auth.currentUser);
    } on FirebaseAuthException catch (e) {
      throw Exception(friendlyAuthError(e));
    }
  }

  /// Maps Firebase Auth error codes to concise user-friendly messages.
  static String friendlyAuthError(FirebaseAuthException e) {
    return switch (e.code) {
      'invalid-email' => 'Please enter a valid email address.',
      'user-not-found' => 'No account found with this email.',
      'wrong-password' => 'Incorrect password. Please try again.',
      'invalid-credential' =>
        'Invalid email or password. Please check your credentials.',
      'email-already-in-use' =>
        'This email is already registered. Please sign in instead.',
      'weak-password' =>
        'Password is too weak. Use at least 6 characters.',
      'operation-not-allowed' =>
        'Email/password sign-in is not enabled for this project.',
      'too-many-requests' =>
        'Too many attempts. Please wait a moment and try again.',
      'network-request-failed' =>
        'Network error. Please check your internet connection.',
      _ => e.message ?? 'Authentication failed. Please try again.',
    };
  }
}
