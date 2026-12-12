import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../core/errors/app_exception.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/prefs_service.dart';
import '../../data/models/app_user.dart';
import '../../widgets/app_snack.dart';

/// Holds the signed-in user and runs every authentication action.
/// Flow: Screen -> AuthController -> AuthService (Firebase in Phase 3).
class AuthController extends GetxController {
  AuthController(this._service, this._prefs);

  final AuthService _service;
  final PrefsService _prefs;

  final currentUser = Rxn<AppUser>();

  /// Changes only on sign-in / sign-out (not on profile edits). Other
  /// controllers listen to this to load or clear per-user data.
  final uid = Rxn<String>();

  final isLoading = false.obs;

  bool get isSignedIn => currentUser.value != null;
  bool get isVerified => currentUser.value?.emailVerified ?? false;

  /// Where to go after a successful sign-in / sign-up.
  String get landingRoute => isVerified ? Routes.home : Routes.verifyEmail;

  String? get rememberedEmail => _prefs.rememberedEmail;

  @override
  void onInit() {
    super.onInit();
    _setUser(_service.currentUser);
  }

  @override
  void onReady() {
    super.onReady();
    if (isSignedIn) _refreshSession();
  }

  /// After an app restart: re-read the account and profile from Firebase and
  /// the API. Silent on failure (offline keeps the cached user).
  Future<void> _refreshSession() async {
    try {
      final fresh = await _service.reloadUser();
      if (fresh.uid == uid.value) currentUser.value = fresh;
    } on Object {
      // Keep what we have.
    }
  }

  Future<bool> signIn(String email, String password, {bool remember = false}) =>
      _run(() async {
        _setUser(await _service.signIn(email: email, password: password));
        await _prefs.setRememberedEmail(remember ? email.trim() : null);
      });

  Future<bool> signUp({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) =>
      _run(() async {
        _setUser(await _service.signUp(
          name: name,
          email: email,
          password: password,
          phone: phone,
        ));
        await _service.sendEmailVerification();
      });

  Future<bool> signInWithGoogle() =>
      _run(() async => _setUser(await _service.signInWithGoogle()));

  Future<void> signOut() async {
    await _service.signOut();
    _setUser(null);
    Get.offAllNamed(Routes.login);
  }

  Future<bool> sendPasswordReset(String email) =>
      _run(() => _service.sendPasswordReset(email.trim()));

  Future<bool> resendVerification() => _run(_service.sendEmailVerification);

  /// Returns true when the email is now verified.
  Future<bool> checkVerified() async {
    final ok = await _run(() async => _setUser(await _service.reloadUser()));
    return ok && isVerified;
  }

  Future<bool> changePassword(String current, String next) =>
      _run(() => _service.changePassword(current: current, next: next));

  Future<bool> updateProfile({
    required String name,
    String? phone,
    String? bio,
  }) =>
      _run(() async => _setUser(await _service.updateProfile(
            name: name,
            phone: phone,
            bio: bio,
          )));

  Future<bool> deleteAccount() async {
    final ok = await _run(_service.deleteAccount);
    if (ok) {
      _setUser(null);
      Get.offAllNamed(Routes.login);
    }
    return ok;
  }

  void _setUser(AppUser? user) {
    currentUser.value = user;
    uid.value = user?.uid;
  }

  /// Runs [action] with a loading flag and a safe error toast. Returns success.
  Future<bool> _run(Future<void> Function() action) async {
    if (isLoading.value) return false;
    isLoading.value = true;
    try {
      await action();
      return true;
    } on Object catch (error) {
      AppSnack.error(errorMessage(error));
      return false;
    } finally {
      isLoading.value = false;
    }
  }
}
