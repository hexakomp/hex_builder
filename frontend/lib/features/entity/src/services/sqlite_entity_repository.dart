import 'package:hex_erp/core/network/api_client.dart';
import 'package:hex_erp/core/network/api_exception.dart';
import 'package:hex_erp/core/services/database_service.dart';
import '../models/entity_model.dart';
import 'entity_repository.dart';

/// Entity repository handling CRUD operations via SQLite.
/// Implements [IEntityRepository] for clean mock injection in tests.
class EntityRepository implements IEntityRepository {
  final DatabaseService _dbService;
  final ApiClient _apiClient;

  EntityRepository({
    DatabaseService? dbService,
    ApiClient? apiClient,
  })  : _dbService = dbService ?? DatabaseService.instance,
        _apiClient = apiClient ?? ApiClient();

  /// Provides access to the API client for testing or remote synchronization.
  ApiClient get apiClientForTesting => _apiClient;

  @override
  Future<List<EntityModel>> fetchList({
    String? category,
    String? status,
    String? searchQuery,
    String? orderBy,
  }) async {
    final whereClauses = <String>[];
    final whereArgs = <Object?>[];

    if (category != null && category.isNotEmpty && category != 'All') {
      whereClauses.add('category = ?');
      whereArgs.add(category);
    }

    if (status != null && status.isNotEmpty && status != 'All') {
      whereClauses.add('status = ?');
      whereArgs.add(status);
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      whereClauses.add('(title LIKE ? OR description LIKE ?)');
      final term = '%${searchQuery.trim()}%';
      whereArgs.add(term);
      whereArgs.add(term);
    }

    final where = whereClauses.isNotEmpty ? whereClauses.join(' AND ') : null;

    final results = await _dbService.query(
      DatabaseService.tableEntities,
      where: where,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: orderBy ?? 'created_at DESC',
    );

    return results.map((map) => EntityModel.fromMap(map)).toList();
  }

  @override
  Future<EntityModel> getById(String id) async {
    final results = await _dbService.query(
      DatabaseService.tableEntities,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (results.isEmpty) {
      throw ApiException(message: 'Entity with ID "$id" not found.', statusCode: 404);
    }

    return EntityModel.fromMap(results.first);
  }

  @override
  Future<EntityModel> create(EntityModel entity) async {
    final id = entity.id.isNotEmpty ? entity.id : 'entity-${DateTime.now().millisecondsSinceEpoch}';
    final toSave = entity.copyWith(id: id);

    await _dbService.insert(
      DatabaseService.tableEntities,
      toSave.toMap(),
    );

    return toSave;
  }

  @override
  Future<EntityModel> update(EntityModel entity) async {
    final count = await _dbService.update(
      DatabaseService.tableEntities,
      entity.toMap(),
      where: 'id = ?',
      whereArgs: [entity.id],
    );

    if (count == 0) {
      throw ApiException(message: 'Failed to update entity "${entity.id}". Record not found.', statusCode: 404);
    }

    return entity;
  }

  @override
  Future<void> delete(String id) async {
    final count = await _dbService.delete(
      DatabaseService.tableEntities,
      where: 'id = ?',
      whereArgs: [id],
    );

    if (count == 0) {
      throw ApiException(message: 'Failed to delete entity "$id". Record not found.', statusCode: 404);
    }
  }

  @override
  Future<int> count() async {
    final results = await _dbService.rawQuery('SELECT COUNT(*) as count FROM ${DatabaseService.tableEntities}');
    return (results.first['count'] as int?) ?? 0;
  }
}
