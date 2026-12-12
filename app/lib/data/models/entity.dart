/// Anything stored through a CrudRepository. [withId] lets a repository assign
/// the id of a newly created record without knowing the concrete type.
abstract interface class Entity<T> {
  int? get id;
  T withId(int id);
}
