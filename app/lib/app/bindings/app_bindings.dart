import 'package:get/get.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_config.dart';
import '../../core/services/api_backed_auth_service.dart';
import '../../core/services/firebase_auth_service.dart';
import '../../core/services/local_notifier.dart';
import '../../core/services/prefs_service.dart';
import '../../data/models/appointment.dart';
import '../../data/models/health_record.dart';
import '../../data/models/medicine.dart';
import '../../data/models/reminder.dart';
import '../../data/repositories/ai_repository.dart';
import '../../data/repositories/record_image_repository.dart';
import '../../data/repositories/api_crud_repository.dart';
import '../../data/repositories/dose_repository.dart';
import '../../data/repositories/notification_prefs_repository.dart';
import '../../data/repositories/notification_repository.dart';
import '../../modules/ai_assistant/chat_controller.dart';
import '../../modules/appointments/appointment_controller.dart';
import '../../modules/authentication/auth_controller.dart';
import '../../modules/dashboard/dose_controller.dart';
import '../../modules/dashboard/home_controller.dart';
import '../../modules/health_records/record_controller.dart';
import '../../modules/medicines/medicine_controller.dart';
import '../../modules/notifications/notification_controller.dart';
import '../../modules/notifications/push_controller.dart';
import '../../modules/notifications/reminder_alarm_controller.dart';
import '../../modules/reminders/reminder_controller.dart';
import '../../modules/search/search_controller.dart';
import '../../modules/settings/appearance_controller.dart';
import '../../modules/settings/notification_prefs_controller.dart';
import '../../modules/shell/shell_controller.dart';

/// Dependency wiring: the ONE place that decides which implementation is used.
/// Auth uses Firebase + the API profile (Phases 3 and 8); medicines, reminders,
/// appointments and records use the REST API (Phase 8). Phase 9 adds the
/// notification, AI, push and local-alarm pieces.
abstract final class AppBindings {
  static Future<void> register() async {
    final prefs = await PrefsService.init();
    Get.put<PrefsService>(prefs, permanent: true);

    // One API gateway for the whole app; it asks Firebase for a fresh token.
    final firebase = FirebaseAuthService();
    final api = ApiClient(baseUrl: apiBaseUrl, tokenProvider: firebase.idToken);

    // Auth + app-wide settings live for the whole app lifetime.
    Get.put(AuthController(ApiBackedAuthService(firebase, api), prefs),
        permanent: true);
    Get.put(AppearanceController(prefs), permanent: true);

    // Data controllers are created on first use and then kept (they hold the
    // list shown by several screens). They clear themselves on sign-out.
    Get.lazyPut(
        () => MedicineController(ApiCrudRepository<Medicine>(
              client: api,
              path: '/api/medicines',
              fromJson: Medicine.fromJson,
              toJson: (m) => m.toJson(),
            )),
        fenix: true);
    Get.lazyPut(
        () => ReminderController(ApiCrudRepository<Reminder>(
              client: api,
              path: '/api/reminders',
              fromJson: Reminder.fromJson,
              toJson: (r) => r.toJson(),
            )),
        fenix: true);
    Get.lazyPut(
        () => AppointmentController(ApiCrudRepository<Appointment>(
              client: api,
              path: '/api/appointments',
              fromJson: Appointment.fromJson,
              toJson: (a) => a.toJson(),
            )),
        fenix: true);
    Get.lazyPut(
        () => RecordController(ApiCrudRepository<HealthRecord>(
              client: api,
              path: '/api/health-records',
              fromJson: HealthRecord.fromJson,
              toJson: (h) => h.toJson(),
            ), images: ApiRecordImageRepository(api)),
        fenix: true);
    Get.lazyPut(() => NotificationController(ApiNotificationRepository(api)),
        fenix: true);
    Get.lazyPut(() => ChatController(ApiAiRepository(api)), fenix: true);

    Get.lazyPut(() => DoseController(ApiDoseRepository(api)), fenix: true);
    Get.lazyPut(() => ShellController(), fenix: true);
    Get.lazyPut(() => HomeController(), fenix: true);
    Get.lazyPut(() => GlobalSearchController(prefs), fenix: true);
    Get.lazyPut(
        () => NotificationPrefsController(prefs, NotificationPrefsRepository(api)),
        fenix: true);

    // Phase 9: push registration + local medicine alarms, created at start so
    // they react to sign-in even before the user opens a notification screen.
    final localNotifier = LocalNotifier();
    Get.put(PushController(api), permanent: true);
    Get.put(ReminderAlarmController(localNotifier), permanent: true);
  }
}
