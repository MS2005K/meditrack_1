import 'package:get/get.dart';

import '../../core/errors/app_exception.dart';
import '../../core/utils/load_status.dart';
import '../../data/models/notification_item.dart';
import '../../data/repositories/notification_repository.dart';
import '../../widgets/app_snack.dart';
import '../authentication/session_aware.dart';

enum NotificationFilter { all, unread, read }

class NotificationController extends GetxController with SessionAware {
  NotificationController(this._repository);

  final NotificationRepository _repository;

  final items = <NotificationItem>[].obs;
  final status = LoadStatus.loading.obs;
  final errorText = RxnString();
  final filter = NotificationFilter.all.obs;

  int get unreadCount => items.where((n) => !n.isRead).length;

  List<NotificationItem> get visible {
    switch (filter.value) {
      case NotificationFilter.all:
        return items;
      case NotificationFilter.unread:
        return items.where((n) => !n.isRead).toList();
      case NotificationFilter.read:
        return items.where((n) => n.isRead).toList();
    }
  }

  @override
  void onSignedIn() => load();

  @override
  void onSignedOut() {
    items.clear();
    filter.value = NotificationFilter.all;
    status.value = LoadStatus.loading;
  }

  Future<void> load() async {
    try {
      items.assignAll(await _repository.list());
      errorText.value = null;
      status.value = LoadStatus.success;
    } on Object catch (error) {
      errorText.value = errorMessage(error);
      status.value = LoadStatus.error;
    }
  }

  Future<void> markRead(int id) => _mutate(() => _repository.markRead(id));

  Future<void> markAllRead() => _mutate(_repository.markAllRead);

  Future<void> clearAll() => _mutate(_repository.clearAll);

  Future<void> _mutate(Future<void> Function() action) async {
    try {
      await action();
      await load();
    } on Object catch (error) {
      AppSnack.error(errorMessage(error));
    }
  }
}
