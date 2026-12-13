import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../utils/reminder_plan.dart';
import 'dose_notification_handler.dart';

/// Thin wrapper over flutter_local_notifications: shows foreground push
/// messages and schedules the medicine alarms (works offline).
class LocalNotifier {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const takenAction = 'taken';
  static const skipAction = 'skip';
  static const undoAction = 'undo';

  /// A dose notification disappears by itself after this long, so an old one
  /// cannot be pressed days later and mark the wrong day.
  static const doseTimeout = Duration(hours: 12);

  static const _plain = NotificationDetails(
    android: AndroidNotificationDetails(
      'meditrack_reminders',
      'Medicine reminders',
      channelDescription: 'Reminders to take your medicines',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  static const _appointment = NotificationDetails(
    android: AndroidNotificationDetails(
      'meditrack_appointments',
      'Appointment reminders',
      channelDescription: 'Reminders for upcoming doctor visits',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  /// Medicine reminder with Taken / Skip buttons in the expanded notification.
  static final dose = NotificationDetails(
    android: AndroidNotificationDetails(
      'meditrack_reminders',
      'Medicine reminders',
      channelDescription: 'Reminders to take your medicines',
      importance: Importance.high,
      priority: Priority.high,
      timeoutAfter: doseTimeout.inMilliseconds,
      actions: const [
        AndroidNotificationAction(takenAction, 'Taken', cancelNotification: true),
        AndroidNotificationAction(skipAction, 'Skip', cancelNotification: true),
      ],
    ),
  );

  /// Confirmation shown for 10 seconds after a dose was marked from a
  /// notification, with an Undo button. It removes itself.
  static const undo = NotificationDetails(
    android: AndroidNotificationDetails(
      'meditrack_undo',
      'Dose confirmations',
      channelDescription: 'Short confirmation with an Undo button',
      importance: Importance.high,
      priority: Priority.high,
      timeoutAfter: 10000,
      actions: [
        AndroidNotificationAction(undoAction, 'Undo', cancelNotification: true),
      ],
    ),
  );

  static const undoPlain = _plain;

  /// Used by [init] and by the background isolate (which has no LocalNotifier).
  static const initSettings = InitializationSettings(
    android: AndroidInitializationSettings('@mipmap/ic_launcher'),
  );

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  Future<void> init() async {
    if (_ready) return;
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation(await FlutterTimezone.getLocalTimezone()));
    await _plugin.initialize(
      initSettings,
      onDidReceiveBackgroundNotificationResponse: doseNotificationBackground,
      onDidReceiveNotificationResponse: (r) => DoseNotificationHandler.handle(r),
    );
    _ready = true;
  }

  /// Asks for the Android 13+ notification permission. Returns true if granted.
  Future<bool> requestPermission() async {
    await init();
    final granted = await _android?.requestNotificationsPermission() ?? false;
    // Without this, Android 12+ delays alarms by many minutes (or skips them).
    if (!(await _android?.canScheduleExactNotifications() ?? true)) {
      await _android?.requestExactAlarmsPermission();
    }
    return granted;
  }

  Future<void> show(int id, String title, String body) async {
    await init();
    await _plugin.show(id, title, body, _plain);
  }

  /// Replaces every scheduled alarm with [alarms].
  Future<void> scheduleAll(List<PlannedAlarm> alarms) async {
    await init();
    await _plugin.cancelAll();
    final mode = (await _android?.canScheduleExactNotifications() ?? false)
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    Future<void> schedule(PlannedAlarm a, AndroidScheduleMode m) => _plugin.zonedSchedule(
          a.id,
          a.title,
          a.body,
          tz.TZDateTime.from(a.at, tz.local),
          a.doseActions ? dose : _appointment,
          payload: a.payload,
          androidScheduleMode: m,
          matchDateTimeComponents: a.weekly ? DateTimeComponents.dayOfWeekAndTime : null,
        );
    for (final a in alarms) {
      try {
        await schedule(a, mode);
      } on Object {
        // Exact alarms refused: fall back so the reminder is still scheduled.
        try {
          await schedule(a, AndroidScheduleMode.inexactAllowWhileIdle);
        } on Object {
          // One bad alarm must not stop the others.
        }
      }
    }
  }

  Future<void> cancelAll() async {
    await init();
    await _plugin.cancelAll();
  }
}
