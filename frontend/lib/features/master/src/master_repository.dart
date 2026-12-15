import 'package:hex_erp/core/config/api_endpoints.dart';
import 'package:hex_erp/core/network/api_client.dart';
import 'package:hex_erp/core/network/api_exception.dart';
import 'package:hex_erp/core/services/storage_service.dart';
import 'master_models.dart';

/// Repository for Hexadmin Master Control Plane endpoints (/api/v1/master/...).
class MasterRepository {
  final ApiClient _apiClient;

  MasterRepository({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient();

  Map<String, String> _masterHeaders() {
    final token = StorageService.instance.getMasterAuthToken();
    if (token == null || token.isEmpty) {
      throw const ApiException(
        message: 'Master session expired. Please sign in as Hexadmin.',
        statusCode: 401,
      );
    }
    return {'Authorization': 'Bearer $token'};
  }

  Future<String> login(String userId, String password) async {
    final response = await _apiClient.post(
      ApiEndpoints.masterLogin,
      body: {'user_id': userId.trim(), 'password': password},
    );
    if (response is! Map<String, dynamic> || response['access_token'] == null) {
      throw const ApiException(message: 'Invalid master login response.');
    }
    final token = response['access_token'].toString();
    await StorageService.instance.setMasterAuthToken(token);
    return token;
  }

  Future<void> logout() async {
    await StorageService.instance.clearMasterSession();
  }

  Future<List<MasterCompany>> fetchCompanies() async {
    final response = await _apiClient.get(
      ApiEndpoints.masterCompanies,
      headers: _masterHeaders(),
    );
    if (response is! List) {
      throw const ApiException(message: 'Invalid companies list response.');
    }
    return response
        .whereType<Map<String, dynamic>>()
        .map(MasterCompany.fromJson)
        .toList();
  }

  Future<MasterCompany> createCompany({
    required String id,
    required String name,
    required String subdomain,
    String? companyContext,
    List<String> modules = const [],
    String adminUserId = 'admin',
    String adminPassword = 'admin123',
  }) async {
    final response = await _apiClient.post(
      ApiEndpoints.masterCompanies,
      headers: _masterHeaders(),
      body: {
        'id': id.trim(),
        'name': name.trim(),
        'subdomain': subdomain.trim(),
        if (companyContext != null && companyContext.trim().isNotEmpty)
          'company_context': companyContext.trim(),
        if (modules.isNotEmpty) 'modules': modules,
        'admin_user_id': adminUserId.trim(),
        'admin_password': adminPassword,
      },
    );
    if (response is! Map<String, dynamic>) {
      throw const ApiException(message: 'Invalid company create response.');
    }
    return MasterCompany.fromJson(response);
  }

  Future<bool> setModuleStatus(
    String companyId,
    String moduleCode, {
    required bool isActive,
  }) async {
    final response = await _apiClient.patch(
      ApiEndpoints.masterModuleStatus(companyId, moduleCode),
      headers: _masterHeaders(),
      body: {'is_active': isActive},
    );
    if (response is! Map<String, dynamic>) {
      throw const ApiException(message: 'Invalid module status response.');
    }
    return response['is_active'] == true;
  }

  Future<MasterCompany> updateCompanyContext(
    String companyId,
    String? companyContext,
  ) async {
    final response = await _apiClient.patch(
      ApiEndpoints.masterCompanyContext(companyId),
      headers: _masterHeaders(),
      body: {'company_context': companyContext},
    );
    if (response is! Map<String, dynamic>) {
      throw const ApiException(message: 'Invalid company context response.');
    }
    return MasterCompany.fromJson(response);
  }

  Future<String> fetchAiInstruction() async {
    final response = await _apiClient.get(
      ApiEndpoints.masterAiInstruction,
      headers: _masterHeaders(),
    );
    if (response is! Map<String, dynamic>) {
      throw const ApiException(message: 'Invalid AI instruction response.');
    }
    return response['value']?.toString() ?? '';
  }

  Future<String> updateAiInstruction(String value) async {
    final response = await _apiClient.put(
      ApiEndpoints.masterAiInstruction,
      headers: _masterHeaders(),
      body: {'value': value},
    );
    if (response is! Map<String, dynamic>) {
      throw const ApiException(message: 'Invalid AI instruction update response.');
    }
    return response['value']?.toString() ?? value;
  }

  Future<void> createEntity({
    required String companyId,
    required String moduleCode,
    required String code,
    required String label,
    String icon = 'file-text',
    List<MasterFieldInput> fields = const [],
  }) async {
    final fieldKeys = fields.map((f) => f.key).toList();
    await _apiClient.post(
      ApiEndpoints.masterCreateEntity(companyId),
      headers: _masterHeaders(),
      body: {
        'module_code': moduleCode.trim(),
        'code': code.trim(),
        'label': label.trim(),
        'icon': icon.trim(),
        'fields': fields.map((f) => f.toJson()).toList(),
        'views': [
          {
            'view_type': 'list',
            'config_json': {'columns': fieldKeys, 'default_sort': 'id'},
          },
          {
            'view_type': 'form',
            'config_json': {'layout': 'two-column', 'submit_label': 'Save $label'},
          },
        ],
      },
    );
  }

  Future<void> addEntityField({
    required String companyId,
    required String entityCode,
    required MasterFieldInput field,
  }) async {
    await _apiClient.post(
      ApiEndpoints.masterAddEntityField(companyId, entityCode),
      headers: _masterHeaders(),
      body: field.toJson(),
    );
  }
}

