import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../core/errors/app_exception.dart';
import '../../core/utils/formatters.dart';
import '../../core/services/dose_notification_handler.dart';
import '../../data/models/dose_log.dart';
import '../../data/repositories/dose_repository.dart';
import '../../widgets/app_snack.dart';
import '../authentication/auth_controller.dart';
import '../authentication/session_aware.dart';

/// Today's taken / skipped marks. Reloads when the app comes back to the
/// foreground so a new day always starts with a clean list.
class DoseController extends GetxController with SessionAware, WidgetsBindingObserver {
  DoseController(this._repository);

  final DoseRepository _repository;

  final logs = <DoseLog>[].obs;

  /// Doses without a reminder time share this slot key.
  static String slotOf(String? time) => time ?? '00:00';

  DoseLog? logFor(int medicineId, String? time) {
    final today = Fmt.dateKey(DateTime.now());
    return logs.firstWhereOrNull(
        (l) => l.medicineId == medicineId && l.date == today && l.time == slotOf(time));
  }

  /// Slot keys already marked today ("medicineId|date|HH:mm"), used by the alarm planner.
  Set<String> get markedSlots => {for (final l in logs) '${l.medicineId}|${l.date}|${l.time}'};

  late final _changes = DoseChangeListener(() {
    if (Get.find<AuthController>().isSignedIn) load();
  });

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    // A dose marked from a notification button changes data in another isolate.
    _changes.start();
  }

  @override
  void onClose() {
    _changes.stop();
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && Get.find<AuthController>().isSignedIn) load();
  }

  @override
  void onSignedIn() => load();

  @override
  void onSignedOut() => logs.clear();

  Future<void> load() async {
    final today = Fmt.dateKey(DateTime.now());
    try {
      logs.assignAll(await _repository.list(from: today, to: today));
    } on Object {
      // Keep what we have; marking a dose will report a real error.
    }
  }

  Future<void> mark(int medicineId, String? time, DoseStatus status) async {
    final DoseLog saved;
    try {
      saved = await _repository.mark(
        medicineId: medicineId,
        date: Fmt.dateKey(DateTime.now()),
        time: slotOf(time),
        status: status,
      );
      logs
        ..removeWhere((l) => l.id == saved.id)
        ..add(saved);
    } on Object catch (error) {
      AppSnack.error(errorMessage(error));
      return;
    }
    // The mark can be undone for 10 seconds only (see AppSnack.undo).
    try {
      AppSnack.undo(
        status == DoseStatus.taken ? 'Marked as taken.' : 'Marked as skipped.',
        () => undo(saved),
      );
    } on Object {
      // No UI attached (unit tests): the mark itself is already saved.
    }
  }

  Future<void> undo(DoseLog log) async {
    try {
      await _repository.undo(log.id);
      logs.removeWhere((l) => l.id == log.id);
    } on Object catch (error) {
      AppSnack.error(errorMessage(error));
    }
  }
}
