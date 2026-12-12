import 'package:get/get.dart';

import 'auth_controller.dart';

/// Mixin for controllers that hold per-user data. It calls [onSignedIn] when a
/// user is (or becomes) signed in and [onSignedOut] on sign-out, so one user's
/// data can never be shown to the next user.
mixin SessionAware on GetxController {
  void onSignedIn();
  void onSignedOut();

  Worker? _sessionWorker;

  @override
  void onInit() {
    super.onInit();
    final auth = Get.find<AuthController>();
    if (auth.isSignedIn) onSignedIn();
    _sessionWorker = ever<String?>(auth.uid, (uid) {
      uid == null ? onSignedOut() : onSignedIn();
    });
  }

  @override
  void onClose() {
    _sessionWorker?.dispose();
    super.onClose();
  }
}
