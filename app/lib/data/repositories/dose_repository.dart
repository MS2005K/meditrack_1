import '../../core/network/api_client.dart';
import '../models/dose_log.dart';

abstract interface class DoseRepository {
  Future<List<DoseLog>> list({required String from, required String to});
  Future<DoseLog> mark({
    required int medicineId,
    required String date,
    required String time,
    required DoseStatus status,
  });
  Future<void> undo(int id);
}

/// Talks to `/api/doses`. The server derives the owner from the Firebase token.
class ApiDoseRepository implements DoseRepository {
  ApiDoseRepository(this._client);

  final ApiClient _client;

  @override
  Future<List<DoseLog>> list({required String from, required String to}) async {
    final data = await _client.get('/api/doses', query: {'from': from, 'to': to}) as List;
    return data.map((e) => DoseLog.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<DoseLog> mark({
    required int medicineId,
    required String date,
    required String time,
    required DoseStatus status,
  }) async {
    final data = await _client.put('/api/doses', body: {
      'medicine_id': medicineId,
      'date': date,
      'time': time,
      'status': status.name,
    });
    return DoseLog.fromJson(data as Map<String, dynamic>);
  }

  @override
  Future<void> undo(int id) async {
    await _client.delete('/api/doses/$id');
  }
}
