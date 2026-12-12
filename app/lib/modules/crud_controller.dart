import 'package:get/get.dart';

import '../core/errors/app_exception.dart';
import '../core/utils/load_status.dart';
import '../data/models/entity.dart';
import '../data/repositories/crud_repository.dart';
import '../widgets/app_snack.dart';
import 'authentication/session_aware.dart';

/// Shared list/save/delete logic for medicines, reminders, appointments and
/// health records (DRY). Subclasses only decide how the list is sorted.
abstract class CrudController<T extends Entity<T>> extends GetxController
    with SessionAware {
  CrudController(this.repository);

  final CrudRepository<T> repository;

  final items = <T>[].obs;
  final status = LoadStatus.loading.obs;
  final errorText = RxnString();
  final isSaving = false.obs;

  /// Sort order for the list shown on screen.
  List<T> sorted(List<T> list) => list;

  @override
  void onSignedIn() => load();

  @override
  void onSignedOut() {
    repository.clear();
    items.clear();
    errorText.value = null;
    status.value = LoadStatus.loading;
  }

  Future<void> load({bool silent = false}) async {
    if (!silent) status.value = LoadStatus.loading;
    try {
      items.assignAll(sorted(await repository.list()));
      errorText.value = null;
      status.value = LoadStatus.success;
    } on Object catch (error) {
      errorText.value = errorMessage(error);
      status.value = LoadStatus.error;
    }
  }

  /// Creates (no id) or updates (has id). Returns true on success.
  Future<bool> save(T item) async => (await saveItem(item)) != null;

  /// Same as [save] but returns the stored item (with its server id), or null
  /// when saving failed.
  Future<T?> saveItem(T item) async {
    if (isSaving.value) return null;
    isSaving.value = true;
    try {
      final saved = item.id == null
          ? await repository.create(item)
          : await repository.update(item);
      await load(silent: true);
      return saved;
    } on Object catch (error) {
      AppSnack.error(errorMessage(error));
      return null;
    } finally {
      isSaving.value = false;
    }
  }

  Future<bool> remove(int id) async {
    try {
      await repository.delete(id);
      await load(silent: true);
      return true;
    } on Object catch (error) {
      AppSnack.error(errorMessage(error));
      return false;
    }
  }

  T? byId(int? id) {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }
}
