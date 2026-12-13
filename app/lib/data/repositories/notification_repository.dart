import '../../core/network/api_client.dart';
import '../models/notification_item.dart';

abstract interface class NotificationRepository {
  Future<List<NotificationItem>> list();
  Future<void> record(String title, String body, String category);
  Future<void> markRead(int id);
  Future<void> markAllRead();
  Future<void> clearAll();
}

/// Notifications stored by the server (reminders, appointment alerts, tips).
class ApiNotificationRepository implements NotificationRepository {
  ApiNotificationRepository(this._client);

  final ApiClient _client;

  @override
  Future<List<NotificationItem>> list() async {
    final data = await _client.get('/api/notifications', query: const {'limit': '100'}) as List;
    return data.map((e) => NotificationItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<void> record(String title, String body, String category) async {
    await _client.post('/api/notifications',
        body: {'title': title, 'body': body, 'category': category});
  }

  @override
  Future<void> markRead(int id) async {
    await _client.post('/api/notifications/$id/read');
  }

  @override
  Future<void> markAllRead() async {
    await _client.post('/api/notifications/read-all');
  }

  @override
  Future<void> clearAll() async {
    await _client.delete('/api/notifications');
  }
}
