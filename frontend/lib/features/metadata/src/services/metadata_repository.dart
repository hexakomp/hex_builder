import 'package:hex_erp/core/config/api_endpoints.dart';
import 'package:hex_erp/core/network/api_client.dart';
import 'package:hex_erp/core/network/api_exception.dart';
import '../models/metadata_models.dart';

/// Repository for FastAPI metadata endpoints (/bootstrap, /views).
class MetadataRepository {
  final ApiClient _apiClient;

  MetadataRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  Future<BootstrapData> fetchBootstrap() async {
    final response = await _apiClient.get(ApiEndpoints.bootstrap);
    if (response is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'Invalid bootstrap response from server.',
      );
    }
    return BootstrapData.fromJson(response);
  }

  Future<ViewConfig> fetchViewConfig(
    String entityCode,
    String viewType,
  ) async {
    final response = await _apiClient.get(
      ApiEndpoints.viewConfig(entityCode, viewType),
    );
    if (response is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'Invalid view config response from server.',
      );
    }
    return ViewConfig.fromJson(response);
  }
}
