import 'package:meditrack/core/errors/app_exception.dart';
import 'package:meditrack/core/services/auth_service.dart';
import 'package:meditrack/data/models/app_user.dart';

/// TEST DOUBLE: in-memory AuthService used by unit tests (production uses
/// FirebaseAuthService).
class FakeAuthService implements AuthService {
  final Map<String, String> _passwords = {};
  final Map<String, AppUser> _users = {};
  AppUser? _current;
  int _counter = 0;

  @override
  AppUser? get currentUser => _current;

  @override
  Future<AppUser> signIn({required String email, required String password}) async {
    await _latency();
    final key = email.trim().toLowerCase();
    if (_passwords[key] != password) {
      throw const AuthException('Incorrect email or password.');
    }
    final user = _users[key]!;
    _current = user;
    return user;
  }

  @override
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) async {
    await _latency();
    final key = email.trim().toLowerCase();
    if (_users.containsKey(key)) {
      throw const AuthException('An account with this email already exists.');
    }
    final user = AppUser(
      uid: 'local-${++_counter}',
      name: name.trim(),
      email: key,
      emailVerified: false,
      createdAt: DateTime.now(),
      phone: phone,
    );
    _users[key] = user;
    _passwords[key] = password;
    return _current = user;
  }

  @override
  Future<AppUser> signInWithGoogle() async {
    throw const AuthException('Google Sign-In is configured in Phase 3.');
  }

  @override
  Future<void> signOut() async => _current = null;

  @override
  Future<void> sendPasswordReset(String email) async => _latency();

  @override
  Future<void> sendEmailVerification() async => _latency();

  @override
  Future<AppUser> reloadUser() async {
    final user = _requireUser();
    return _save(user.copyWith(emailVerified: true));
  }

  @override
  Future<void> changePassword({required String current, required String next}) async {
    final user = _requireUser();
    if (_passwords[user.email] != current) {
      throw const AuthException('Current password is incorrect.');
    }
    _passwords[user.email] = next;
  }

  @override
  Future<AppUser> updateProfile({
    required String name,
    String? phone,
    String? bio,
  }) async {
    final user = _requireUser();
    return _save(AppUser(
      uid: user.uid,
      name: name.trim(),
      email: user.email,
      emailVerified: user.emailVerified,
      createdAt: user.createdAt,
      phone: phone,
      bio: bio,
    ));
  }

  @override
  Future<void> deleteAccount() async {
    final user = _requireUser();
    _users.remove(user.email);
    _passwords.remove(user.email);
    _current = null;
  }

  AppUser _requireUser() =>
      _current ?? (throw const AuthException('You are signed out.'));

  AppUser _save(AppUser user) {
    _users[user.email] = user;
    return _current = user;
  }

  Future<void> _latency() =>
      Future<void>.delayed(const Duration(milliseconds: 500));
}
