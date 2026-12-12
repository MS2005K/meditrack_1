import '../models/entity.dart';

/// What every list-style feature (medicines, reminders, appointments, health
/// records) needs from storage. Phase 8 adds an API-backed implementation;
/// controllers only know this interface (Dependency Inversion).
abstract interface class CrudRepository<T extends Entity<T>> {
  Future<List<T>> list();
  Future<T> get(int id);
  Future<T> create(T item);
  Future<T> update(T item);
  Future<void> delete(int id);

  /// Drop any data held for the previous user (called on sign-out).
  void clear();
}
