import '../models/entity_model.dart';

/// Contract for entity CRUD operations.
/// Implement this interface to swap between local SQLite, remote API, or mock backends.
abstract class IEntityRepository {
  /// Fetches entities with optional filtering and search.
  Future<List<EntityModel>> fetchList({
    String? category,
    String? status,
    String? searchQuery,
    String? orderBy,
  });

  /// Gets a single entity by ID.
  Future<EntityModel> getById(String id);

  /// Creates a new entity record.
  Future<EntityModel> create(EntityModel entity);

  /// Updates an existing entity record.
  Future<EntityModel> update(EntityModel entity);

  /// Deletes an entity record by ID.
  Future<void> delete(String id);

  /// Returns the total count of entity records.
  Future<int> count();
}
