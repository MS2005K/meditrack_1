import '../../core/network/api_client.dart';

/// Server copy of the four notification switches (`notification_preferences`).
class NotificationPrefsRepository {
  NotificationPrefsRepository(this._client);

  final ApiClient _client;

  Future<Map<String, bool>> load() async => _parse(await _client.get('/api/notification-preferences'));

  Future<Map<String, bool>> save(Map<String, bool> values) async =>
      _parse(await _client.put('/api/notification-preferences', body: values));

  Map<String, bool> _parse(dynamic data) {
    final map = data as Map<String, dynamic>;
    return {for (final e in map.entries) if (e.value is bool) e.key: e.value as bool};
  }
}
