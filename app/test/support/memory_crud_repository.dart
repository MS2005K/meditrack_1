import 'package:meditrack/core/errors/app_exception.dart';
import 'package:meditrack/data/models/entity.dart';
import 'package:meditrack/data/repositories/crud_repository.dart';

/// In-memory CrudRepository for unit tests only (production uses the API).
class MemoryCrudRepository<T extends Entity<T>> implements CrudRepository<T> {
  final Map<int, T> _items = {};
  int _nextId = 1;

  @override
  Future<List<T>> list() async => _items.values.toList();

  @override
  Future<T> get(int id) async => _items[id] ?? (throw const NotFoundException());

  @override
  Future<T> create(T item) async {
    final saved = item.withId(_nextId++);
    _items[saved.id!] = saved;
    return saved;
  }

  @override
  Future<T> update(T item) async {
    final id = item.id;
    if (id == null || !_items.containsKey(id)) throw const NotFoundException();
    _items[id] = item;
    return item;
  }

  @override
  Future<void> delete(int id) async {
    if (_items.remove(id) == null) throw const NotFoundException();
  }

  @override
  void clear() {
    _items.clear();
    _nextId = 1;
  }
}
