import 'package:hex_erp/core/config/api_endpoints.dart';
import 'package:hex_erp/core/network/api_client.dart';
import 'package:hex_erp/core/network/api_exception.dart';
import '../models/dynamic_record.dart';

/// Repository for dynamic metadata-driven entity CRUD (/api/v1/data/{entity_code}).
class DynamicEntityRepository {
  final ApiClient _apiClient;

  DynamicEntityRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  Future<PaginatedRecords> queryRecords(
    String entityCode, {
    String? search,
    Map<String, dynamic>? filters,
    int skip = 0,
    int limit = 50,
  }) async {
    final body = <String, dynamic>{
      'skip': skip,
      'limit': limit,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (filters != null && filters.isNotEmpty) 'filters': filters,
    };

    final response = await _apiClient.post(
      ApiEndpoints.queryRecords(entityCode),
      body: body,
    );

    if (response is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'Invalid query response format from server.',
      );
    }
    return PaginatedRecords.fromJson(response);
  }

  Future<DynamicRecord> createRecord(
    String entityCode,
    Map<String, dynamic> payload,
  ) async {
    final response = await _apiClient.post(
      ApiEndpoints.createRecord(entityCode),
      body: payload,
    );

    if (response is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'Invalid create response format from server.',
      );
    }
    return DynamicRecord.fromJson(response);
  }

  Future<DynamicRecord> getRecord(
    String entityCode,
    int recordId,
  ) async {
    final response = await _apiClient.get(
      ApiEndpoints.getRecord(entityCode, recordId),
    );

    if (response is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'Invalid get response format from server.',
      );
    }
    return DynamicRecord.fromJson(response);
  }

  Future<DynamicRecord> patchRecord(
    String entityCode,
    int recordId,
    Map<String, dynamic> patchPayload,
  ) async {
    final response = await _apiClient.patch(
      ApiEndpoints.patchRecord(entityCode, recordId),
      body: patchPayload,
    );

    if (response is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'Invalid patch response format from server.',
      );
    }
    return DynamicRecord.fromJson(response);
  }

  Future<void> deleteRecord(
    String entityCode,
    int recordId,
  ) async {
    await _apiClient.delete(
      ApiEndpoints.deleteRecord(entityCode, recordId),
    );
  }
}
