import '../../data/models/app_user.dart';
import '../errors/app_exception.dart';
import '../network/api_client.dart';
import 'auth_service.dart';

/// Adds the MySQL profile on top of an identity provider (Decorator pattern).
/// [_inner] (Firebase) proves who the user is; the API stores name, phone and
/// bio. After every sign-in the profile row is created if missing
/// (`POST /api/auth/sync`), so the data endpoints can find the user.
class ApiBackedAuthService implements AuthService {
  ApiBackedAuthService(this._inner, this._api);

  final AuthService _inner;
  final ApiClient _api;

  AppUser? _cached;

  @override
  AppUser? get currentUser {
    final user = _inner.currentUser;
    if (user == null) return null;
    final cached = _cached;
    return cached != null && cached.uid == user.uid
        ? _merge(user, cached.name, cached.phone, cached.bio)
        : user;
  }

  @override
  Future<AppUser> signIn({required String email, required String password}) =>
      _withProfile(() => _inner.signIn(email: email, password: password));

  @override
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) =>
      _withProfile(
        () => _inner.signUp(
          name: name,
          email: email,
          password: password,
          phone: phone,
        ),
        name: name,
        phone: phone,
      );

  @override
  Future<AppUser> signInWithGoogle() => _withProfile(_inner.signInWithGoogle);

  @override
  Future<AppUser> reloadUser() async {
    final user = await _inner.reloadUser();
    return _sync(user);
  }

  @override
  Future<AppUser> updateProfile({
    required String name,
    String? phone,
    String? bio,
  }) async {
    final user = _inner.currentUser ??
        (throw const AuthException('You are signed out.'));
    // Server first: if it rejects the data, nothing has changed anywhere.
    final data = await _api.put('/api/users/me', body: {
      'name': name.trim(),
      'phone': phone,
      'bio': bio,
    }) as Map<String, dynamic>;
    await _inner.updateProfile(name: name, phone: phone, bio: bio);
    return _remember(user, data);
  }

  /// The API deletes the rows and then the Firebase account, so the client
  /// only needs to clear its local session afterwards.
  @override
  Future<void> deleteAccount() async {
    await _api.delete('/api/users/me');
    _cached = null;
    await _inner.signOut();
  }

  @override
  Future<void> signOut() async {
    _cached = null;
    await _inner.signOut();
  }

  @override
  Future<void> sendPasswordReset(String email) =>
      _inner.sendPasswordReset(email);

  @override
  Future<void> sendEmailVerification() => _inner.sendEmailVerification();

  @override
  Future<void> changePassword({
    required String current,
    required String next,
  }) =>
      _inner.changePassword(current: current, next: next);

  /// Signs in with [identity], then syncs the profile. If the profile cannot
  /// be synced the Firebase session is closed again, so the app never ends up
  /// half signed-in.
  Future<AppUser> _withProfile(
    Future<AppUser> Function() identity, {
    String? name,
    String? phone,
  }) async {
    final user = await identity();
    try {
      final synced = await _sync(user, name: name);
      if (phone == null || phone.trim().isEmpty) return synced;
      final data = await _api.put('/api/users/me', body: {
        'name': synced.name,
        'phone': phone.trim(),
        'bio': synced.bio,
      }) as Map<String, dynamic>;
      return _remember(user, data);
    } on Object {
      await _inner.signOut();
      _cached = null;
      rethrow;
    }
  }

  Future<AppUser> _sync(AppUser user, {String? name}) async {
    final data = await _api.post('/api/auth/sync',
        body: name == null ? <String, dynamic>{} : {'name': name.trim()}) as Map<String, dynamic>;
    return _remember(user, data);
  }

  AppUser _remember(AppUser user, Map<String, dynamic> data) {
    final merged = _merge(
      user,
      data['name'] as String?,
      data['phone'] as String?,
      data['bio'] as String?,
    );
    _cached = merged;
    return merged;
  }

  AppUser _merge(AppUser user, String? name, String? phone, String? bio) =>
      AppUser(
        uid: user.uid,
        name: name ?? user.name,
        email: user.email,
        emailVerified: user.emailVerified,
        createdAt: user.createdAt,
        phone: phone,
        bio: bio,
      );
}
