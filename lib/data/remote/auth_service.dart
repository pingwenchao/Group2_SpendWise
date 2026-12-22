import 'dart:async';

/// Lightweight authenticated identity emitted by [AuthService].
class AuthSessionUser {
  final String uid;
  final String name;
  final String email;
  final bool emailVerified;

  const AuthSessionUser({
    required this.uid,
    required this.name,
    required this.email,
    this.emailVerified = false,
  });

  AuthSessionUser copyWith({
    String? name,
    String? email,
    bool? emailVerified,
  }) {
    return AuthSessionUser(
      uid: uid,
      name: name ?? this.name,
      email: email ?? this.email,
      emailVerified: emailVerified ?? this.emailVerified,
    );
  }
}

/// Frozen auth contract supporting the full Week 9 Firebase Auth lifecycle:
/// register, sign in, sign out, password reset, display name edit, email
/// verification, and reload.
abstract class AuthService {
  bool get isFirebaseBacked;
  Stream<AuthSessionUser?> get authStateChanges;
  AuthSessionUser? get currentUser;

  Future<AuthSessionUser> register({
    required String name,
    required String email,
    required String password,
  });

  Future<AuthSessionUser> signIn({
    required String email,
    required String password,
  });

  Future<void> signOut();
  Future<void> sendPasswordResetEmail(String email);
  Future<AuthSessionUser> updateDisplayName(String name);
  Future<void> sendEmailVerification();
  Future<AuthSessionUser?> reloadUser();
}

/// Offline-safe fallback auth service used when Firebase config is absent
/// or during deterministic automated testing.
class LocalPreviewAuthService implements AuthService {
  final StreamController<AuthSessionUser?> _controller =
      StreamController<AuthSessionUser?>.broadcast();
  final Map<String, ({String name, String password, String uid})> _accounts =
      {};

  AuthSessionUser? _currentUser;

  @override
  bool get isFirebaseBacked => false;

  @override
  Stream<AuthSessionUser?> get authStateChanges => _controller.stream;

  @override
  AuthSessionUser? get currentUser => _currentUser;

  String _uidForEmail(String email) {
    final normalized = email.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_');
    return 'local_$normalized';
  }

  @override
  Future<AuthSessionUser> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final key = email.trim().toLowerCase();
    if (_accounts.containsKey(key)) {
      throw Exception('This email is already registered. Switch to Sign In.');
    }
    final uid = _uidForEmail(key);
    _accounts[key] = (name: name.trim(), password: password, uid: uid);
    _currentUser = AuthSessionUser(
      uid: uid,
      name: name.trim(),
      email: key,
      emailVerified: false,
    );
    _controller.add(_currentUser);
    return _currentUser!;
  }

  @override
  Future<AuthSessionUser> signIn({
    required String email,
    required String password,
  }) async {
    final key = email.trim().toLowerCase();
    final record = _accounts[key];
    if (record != null && record.password != password) {
      throw Exception('Invalid email or password. Please try again.');
    }
    final name = record?.name ?? key.split('@').first;
    final uid = record?.uid ?? _uidForEmail(key);
    _accounts.putIfAbsent(key, () => (name: name, password: password, uid: uid));
    _currentUser = AuthSessionUser(
      uid: uid,
      name: name,
      email: key,
      emailVerified: false,
    );
    _controller.add(_currentUser);
    return _currentUser!;
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _controller.add(null);
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    // No-op in local offline preview mode.
  }

  @override
  Future<AuthSessionUser> updateDisplayName(String name) async {
    final user = _currentUser;
    if (user == null) {
      throw Exception('No active user session.');
    }
    final trimmed = name.trim();
    final updated = user.copyWith(name: trimmed);
    _currentUser = updated;
    final existing = _accounts[user.email];
    if (existing != null) {
      _accounts[user.email] = (
        name: trimmed,
        password: existing.password,
        uid: existing.uid,
      );
    }
    _controller.add(_currentUser);
    return updated;
  }

  @override
  Future<void> sendEmailVerification() async {
    // Simulated in local preview mode.
  }

  @override
  Future<AuthSessionUser?> reloadUser() async => _currentUser;
}
