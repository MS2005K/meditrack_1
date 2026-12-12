import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'support/fake_auth_service.dart';
import 'package:meditrack/core/services/prefs_service.dart';
import 'package:meditrack/data/models/medicine.dart';
import 'support/memory_crud_repository.dart';
import 'package:meditrack/modules/authentication/auth_controller.dart';
import 'package:meditrack/modules/medicines/medicine_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AuthController auth;
  late MedicineController medicines;

  setUp(() async {
    Get.testMode = true;
    Get.reset();
    SharedPreferences.setMockInitialValues({});
    final prefs = await PrefsService.init();
    auth = Get.put(AuthController(FakeAuthService(), prefs));
    medicines = Get.put(MedicineController(MemoryCrudRepository<Medicine>()));
  });

  tearDown(Get.reset);

  Medicine sample() {
    final now = DateTime.now();
    return Medicine(
      name: 'Panadol',
      dosage: '500 mg',
      form: 'Tablet',
      startDate: now,
      createdAt: now,
      updatedAt: now,
    );
  }

  test('saving a medicine updates the observable list', () async {
    await auth.signUp(name: 'Ali Ahmed', email: 'ali@example.com', password: 'abcd1234');
    expect(await medicines.save(sample()), isTrue);
    expect(medicines.items.length, 1);
    expect(medicines.items.first.id, isNotNull);
  });

  test('signing out clears data so the next user never sees it', () async {
    await auth.signUp(name: 'Ali Ahmed', email: 'ali@example.com', password: 'abcd1234');
    await medicines.save(sample());

    auth.uid.value = null; // what signOut() does (without navigation)
    expect(medicines.items, isEmpty);

    auth.uid.value = 'another-user';
    await medicines.load();
    expect(medicines.items, isEmpty);
  });

  test('sign-up signs the user in', () async {
    await auth.signUp(name: 'Ali Ahmed', email: 'ali@example.com', password: 'abcd1234');
    expect(auth.isSignedIn, isTrue);
  });
}
