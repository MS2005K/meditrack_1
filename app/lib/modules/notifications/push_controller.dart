import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../core/network/api_client.dart';
import '../authentication/session_aware.dart';
import '../../widgets/app_snack.dart';
import 'notification_controller.dart';

/// Registers this phone's FCM token with the API and shows pushes that arrive
/// while the app is open. On sign-out the token is deleted locally, so FCM
/// stops delivering the old user's notifications to this phone.
class PushController extends GetxController with SessionAware {
  PushController(this._client);

  final ApiClient _client;
  final _messaging = FirebaseMessaging.instance;
  final _subs = <StreamSubscription<Object?>>[];

  @override
  void onSignedIn() => _start();

  @override
  void onSignedOut() {
    _stopListening();
    _messaging.deleteToken().catchError((Object _) {});
  }

  Future<void> _start() async {
    _stopListening();
    try {
      final settings = await _messaging.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;
      await _register(await _messaging.getToken());
      _subs
        ..add(_messaging.onTokenRefresh.listen(_register))
        ..add(FirebaseMessaging.onMessage.listen(_onForeground));
    } on Object {
      // Push is optional: the app (and local alarms) keep working without it.
    }
  }

  Future<void> _register(String? token) async {
    if (token == null) return;
    try {
      await _client.post('/api/devices', body: {'token': token, 'platform': 'android'});
    } on Object {
      // Retried on the next sign-in or token refresh.
    }
  }

  Future<void> _onForeground(RemoteMessage message) async {
    final n = message.notification;
    if (n != null) {
      // App is open: show it inside the app instead of the system tray.
      AppSnack.banner(
        n.title ?? 'MediTrack',
        n.body ?? '',
        onTap: () => Get.toNamed(Routes.notifications),
      );
    }
    if (Get.isRegistered<NotificationController>()) {
      unawaited(Get.find<NotificationController>().load());
    }
  }

  void _stopListening() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
  }
}
