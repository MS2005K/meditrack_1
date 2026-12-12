import 'dart:typed_data';

import '../../core/network/api_client.dart';

/// Photo attached to a health record (one per record, stored on the server).
abstract class RecordImageRepository {
  Future<void> upload(int recordId, Uint8List bytes, String mimeType);
  Future<Uint8List> fetch(int recordId);
  Future<void> delete(int recordId);
}

class ApiRecordImageRepository implements RecordImageRepository {
  ApiRecordImageRepository(this._client);
  final ApiClient _client;

  String _path(int id) => '/api/health-records/$id/image';

  @override
  Future<void> upload(int recordId, Uint8List bytes, String mimeType) =>
      _client.putBytes(_path(recordId), bytes, mimeType);

  @override
  Future<Uint8List> fetch(int recordId) => _client.getBytes(_path(recordId));

  @override
  Future<void> delete(int recordId) => _client.delete(_path(recordId));
}
