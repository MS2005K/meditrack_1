import 'package:get/get.dart';

import '../../core/errors/app_exception.dart';
import '../../core/services/prefs_service.dart';
import '../../data/repositories/notification_prefs_repository.dart';
import '../../widgets/app_snack.dart';
import '../authentication/session_aware.dart';

/// Notification on/off switches. The server copy is the source of truth (the
/// backend honours it before sending push); [PrefsService] is a local cache so
/// the screen and the local reminder alarms work offline.
class NotificationPrefsController extends GetxController with SessionAware {
  NotificationPrefsController(this._prefs, this._repository);

  final PrefsService _prefs;
  final NotificationPrefsRepository _repository;

  static const medicineReminders = 'medicine_reminders';
  static const appointmentReminders = 'appointment_reminders';
  static const healthTips = 'health_tips';
  static const push = 'push';
  static const _keys = [medicineReminders, appointmentReminders, healthTips, push];

  late final values = <String, bool>{for (final key in _keys) key: _prefs.flag(key)}.obs;

  @override
  void onSignedIn() => _pull();

  @override
  void onSignedOut() {
    for (final key in _keys) {
      values[key] = _prefs.flag(key);
    }
  }

  Future<void> _pull() async {
    try {
      _apply(await _repository.load());
    } on Object {
      // Keep the cached values when offline.
    }
  }

  Future<void> set(String key, bool value) async {
    final previous = Map<String, bool>.of(values);
    _apply({key: value});
    try {
      _apply(await _repository.save(Map<String, bool>.of(values)));
    } on Object catch (error) {
      _apply(previous);
      AppSnack.error(errorMessage(error));
    }
  }

  void _apply(Map<String, bool> next) {
    next.forEach((key, value) {
      if (!_keys.contains(key)) return;
      values[key] = value;
      _prefs.setFlag(key, value);
    });
  }
}
