import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../modules/authentication/auth_controller.dart';
import 'app_routes.dart';

/// Route guard for private screens.
/// Not signed in -> login. Signed in but email unverified -> verify-email.
class AuthGuard extends GetMiddleware {
  AuthGuard({this.requireVerified = true});

  final bool requireVerified;

  @override
  RouteSettings? redirect(String? route) {
    final auth = Get.find<AuthController>();
    if (!auth.isSignedIn) return const RouteSettings(name: Routes.login);
    if (requireVerified && !auth.isVerified) {
      return const RouteSettings(name: Routes.verifyEmail);
    }
    return null;
  }
}

/// Keeps signed-in users out of login/signup.
class GuestGuard extends GetMiddleware {
  @override
  RouteSettings? redirect(String? route) {
    final auth = Get.find<AuthController>();
    return auth.isSignedIn ? RouteSettings(name: auth.landingRoute) : null;
  }
}
