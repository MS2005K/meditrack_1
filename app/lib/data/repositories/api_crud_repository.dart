import '../../core/errors/app_exception.dart';
import '../../core/network/api_client.dart';
import '../models/entity.dart';
import 'crud_repository.dart';

/// CrudRepository backed by the REST API (one class serves medicines,
/// reminders, appointments and health records). The server decides the owner
/// from the Firebase token, so no user id is ever sent.
class ApiCrudRepository<T extends Entity<T>> implements CrudRepository<T> {
  ApiCrudRepository({
    required ApiClient client,
    required String path,
    required T Function(Map<String, dynamic> json) fromJson,
    required Map<String, dynamic> Function(T item) toJson,
  })  : _client = client,
        _path = path,
        _fromJson = fromJson,
        _toJson = toJson;

  final ApiClient _client;
  final String _path;
  final T Function(Map<String, dynamic>) _fromJson;
  final Map<String, dynamic> Function(T) _toJson;

  @override
  Future<List<T>> list() async {
    final data = await _client.get(_path, query: const {'limit': '500'});
    return _parse(() => (data as List)
        .map((e) => _fromJson(e as Map<String, dynamic>))
        .toList());
  }

  @override
  Future<T> get(int id) async {
    final data = await _client.get('$_path/$id');
    return _parse(() => _fromJson(data as Map<String, dynamic>));
  }

  @override
  Future<T> create(T item) async {
    final data = await _client.post(_path, body: _toJson(item));
    return _parse(() => _fromJson(data as Map<String, dynamic>));
  }

  @override
  Future<T> update(T item) async {
    final id = item.id;
    if (id == null) throw const NotFoundException();
    final data = await _client.put('$_path/$id', body: _toJson(item));
    return _parse(() => _fromJson(data as Map<String, dynamic>));
  }

  @override
  Future<void> delete(int id) async {
    await _client.delete('$_path/$id');
  }

  /// Nothing is cached here, so there is nothing to drop on sign-out.
  @override
  void clear() {}

  R _parse<R>(R Function() convert) {
    try {
      return convert();
    } on TypeError {
      throw const AppException('Unexpected response from the server.');
    } on FormatException {
      throw const AppException('Unexpected response from the server.');
    }
  }
}
