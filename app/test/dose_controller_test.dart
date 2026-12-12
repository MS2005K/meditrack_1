import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:meditrack/core/services/prefs_service.dart';
import 'package:meditrack/core/utils/formatters.dart';
import 'package:meditrack/data/models/dose_log.dart';
import 'package:meditrack/data/repositories/dose_repository.dart';
import 'package:meditrack/modules/authentication/auth_controller.dart';
import 'package:meditrack/modules/dashboard/dose_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_auth_service.dart';

class _FakeDoseRepository implements DoseRepository {
  final saved = <DoseLog>[];
  var _next = 1;

  @override
  Future<List<DoseLog>> list({required String from, required String to}) async =>
      saved.where((l) => l.date.compareTo(from) >= 0 && l.date.compareTo(to) <= 0).toList();

  @override
  Future<DoseLog> mark({
    required int medicineId,
    required String date,
    required String time,
    required DoseStatus status,
  }) async {
    saved.removeWhere((l) => l.medicineId == medicineId && l.date == date && l.time == time);
    final log = DoseLog(id: _next++, medicineId: medicineId, date: date, time: time, status: status);
    saved.add(log);
    return log;
  }

  @override
  Future<void> undo(int id) async => saved.removeWhere((l) => l.id == id);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeDoseRepository repo;
  late DoseController controller;

  setUp(() async {
    Get.testMode = true;
    Get.reset();
    SharedPreferences.setMockInitialValues({});
    Get.put(AuthController(FakeAuthService(), await PrefsService.init()));
    repo = _FakeDoseRepository();
    controller = DoseController(repo);
  });

  tearDown(Get.reset);

  test('mark stores the slot and logFor finds it', () async {
    await controller.mark(1, '08:00', DoseStatus.taken);
    expect(controller.logFor(1, '08:00')?.status, DoseStatus.taken);
    expect(controller.logFor(1, '20:00'), isNull);
  });

  test('re-marking the same slot replaces it', () async {
    await controller.mark(1, '08:00', DoseStatus.skipped);
    await controller.mark(1, '08:00', DoseStatus.taken);
    expect(controller.logs, hasLength(1));
    expect(controller.logFor(1, '08:00')?.status, DoseStatus.taken);
  });

  test('undo removes the mark', () async {
    await controller.mark(1, null, DoseStatus.taken);
    expect(controller.logFor(1, null), isNotNull);
    await controller.undo(controller.logFor(1, null)!);
    expect(controller.logs, isEmpty);
  });

  test('markedSlots uses the same key as the alarm planner', () async {
    await controller.mark(2, '09:30', DoseStatus.taken);
    expect(controller.markedSlots, {'2|${Fmt.dateKey(DateTime.now())}|09:30'});
  });
}
