import 'dart:isolate';
import 'dart:ui';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../data/models/dose_log.dart';
import '../../data/repositories/dose_repository.dart';
import '../../firebase_options.dart';
import '../network/api_client.dart';
import '../network/api_config.dart';
import '../utils/dose_payload.dart';
import 'local_notifier.dart';

/// Entry point Android calls (in a separate isolate, even with the app closed)
/// when a notification button is pressed.
@pragma('vm:entry-point')
Future<void> doseNotificationBackground(NotificationResponse response) =>
    DoseNotificationHandler.handle(response);

/// Marks a dose Taken / Skipped (or undoes it) straight from the notification.
/// It talks to the same REST API with the signed-in user's Firebase token, so
/// the server still decides the owner. If the user is signed out or offline
/// nothing is changed and a short message tells them to open the app.
class DoseNotificationHandler {
  /// Port the running app listens on, to refresh its list after a change.
  static const portName = 'meditrack_dose_changed';

  static Future<void> handle(NotificationResponse response) async {
    final action = response.actionId;
    final payload = DosePayload.decode(response.payload);
    if (payload == null) return; // a plain tap: the app simply opens
    if (action != LocalNotifier.takenAction &&
        action != LocalNotifier.skipAction &&
        action != LocalNotifier.undoAction) {
      return;
    }

    final plugin = FlutterLocalNotificationsPlugin();
    await plugin.initialize(LocalNotifier.initSettings);
    try {
      final repo = await _repository();
      if (action == LocalNotifier.undoAction) {
        if (payload.logId != null) await repo.undo(payload.logId!);
      } else {
        final status =
            action == LocalNotifier.takenAction ? DoseStatus.taken : DoseStatus.skipped;
        final now = DateTime.now();
        final date = payload.dateKey(now);
        final saved = await repo.mark(
            medicineId: payload.medicineId,
            date: date,
            time: payload.time,
            status: status);
        await _cancelFollowUps(plugin, payload, date);
        await plugin.show(
          _confirmId(payload),
          status == DoseStatus.taken ? 'Dose marked as taken' : 'Dose marked as skipped',
          'Pressed by mistake? Undo within 10 seconds.',
          LocalNotifier.undo,
          payload: DosePayload(
                  kind: payload.kind,
                  medicineId: payload.medicineId,
                  time: payload.time,
                  date: date,
                  logId: saved.id)
              .encode(),
        );
      }
      IsolateNameServer.lookupPortByName(portName)?.send('changed');
    } on Object {
      await plugin.show(
        _confirmId(payload),
        'Could not update your dose',
        'Open MediTrack and mark it there.',
        LocalNotifier.undoPlain,
      );
    }
  }

  static int _confirmId(DosePayload p) => 700000000 + (p.medicineId % 100000) * 10;

  static Future<DoseRepository> _repository() async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    }
    final client = ApiClient(
      baseUrl: apiBaseUrl,
      // The first auth event is the restored session (or null if signed out).
      tokenProvider: () async {
        final user = await FirebaseAuth.instance.authStateChanges().first;
        return user == null ? null : await user.getIdToken();
      },
    );
    return ApiDoseRepository(client);
  }

  /// Drops the pending "did you take it?" reminders of the dose just marked.
  static Future<void> _cancelFollowUps(
      FlutterLocalNotificationsPlugin plugin, DosePayload p, String date) async {
    for (final n in await plugin.pendingNotificationRequests()) {
      final q = DosePayload.decode(n.payload);
      if (q != null &&
          q.isFollowUp &&
          q.medicineId == p.medicineId &&
          q.time == p.time &&
          q.date == date) {
        await plugin.cancel(n.id);
      }
    }
  }
}

/// Listens (in the app's own isolate) for "a dose changed" messages.
class DoseChangeListener {
  DoseChangeListener(this.onChanged);
  final void Function() onChanged;
  final _port = ReceivePort();

  void start() {
    IsolateNameServer.removePortNameMapping(DoseNotificationHandler.portName);
    IsolateNameServer.registerPortWithName(_port.sendPort, DoseNotificationHandler.portName);
    _port.listen((_) => onChanged());
  }

  void stop() {
    IsolateNameServer.removePortNameMapping(DoseNotificationHandler.portName);
    _port.close();
  }
}
