import 'dart:convert';
import 'package:hex_erp/core/config/api_endpoints.dart';
import 'package:hex_erp/core/network/api_client.dart';
import 'package:hex_erp/core/network/api_exception.dart';
import 'package:hex_erp/core/services/storage_service.dart';
import '../models/login_request.dart';
import '../models/user_model.dart';
import 'auth_repository.dart';

/// Remote FastAPI authentication repository using /api/v1/auth/* and /api/v1/users/me.
class AuthRepository implements IAuthRepository {
  final StorageService _storageService;
  final ApiClient _apiClient;

  AuthRepository({
    StorageService? storageService,
    ApiClient? apiClient,
  })  : _storageService = storageService ?? StorageService.instance,
        _apiClient = apiClient ?? ApiClient();

  ApiClient get apiClientForTesting => _apiClient;

  @override
  Future<UserModel> login(LoginRequest request) async {
    final endpoint =
        request.isPin ? ApiEndpoints.loginPin : ApiEndpoints.login;
    final tokenResponse = await _apiClient.post(
      endpoint,
      body: request.toJson(),
    );

    if (tokenResponse is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'Unexpected response format from login endpoint.',
      );
    }

    final accessToken = tokenResponse['access_token']?.toString() ?? '';
    final refreshToken = tokenResponse['refresh_token']?.toString();
    if (accessToken.isEmpty) {
      throw const ApiException(
        message: 'Authentication succeeded but no access token was returned.',
      );
    }

    await _storageService.setAuthToken(accessToken);
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _storageService.setRefreshToken(refreshToken);
    }

    // Fetch authenticated user profile from /api/v1/users/me
    final userResponse = await _apiClient.get(ApiEndpoints.profile);
    if (userResponse is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'Failed to load user profile from /users/me.',
      );
    }

    final user = UserModel.fromMap(userResponse).copyWith(token: accessToken);
    await _storageService.setUserData(jsonEncode(user.toJson()));
    return user;
  }

  @override
  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final response = await _apiClient.post(
      ApiEndpoints.register,
      body: {
        'user_id': email.trim(),
        'full_name': name.trim(),
        'password': password,
      },
    );

    if (response is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'Unexpected response format from signup endpoint.',
      );
    }

    final tokenMap = response['token'] as Map<String, dynamic>?;
    final userMap = response['user'] as Map<String, dynamic>?;
    final accessToken = tokenMap?['access_token']?.toString() ?? '';
    final refreshToken = tokenMap?['refresh_token']?.toString();

    if (accessToken.isNotEmpty) {
      await _storageService.setAuthToken(accessToken);
    }
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _storageService.setRefreshToken(refreshToken);
    }

    final user = userMap != null
        ? UserModel.fromMap(userMap).copyWith(token: accessToken)
        : UserModel(
            id: email.trim(),
            userId: email.trim(),
            name: name.trim(),
            email: email.trim(),
            token: accessToken,
            createdAt: DateTime.now(),
          );

    await _storageService.setUserData(jsonEncode(user.toJson()));
    return user;
  }

  @override
  UserModel? getCurrentUser() {
    try {
      final token = _storageService.getAuthToken();
      final userJson = _storageService.getUserData();
      if (token == null || token.isEmpty || userJson == null) return null;
      final map = jsonDecode(userJson) as Map<String, dynamic>;
      return UserModel.fromMap(map).copyWith(token: token);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> logout() async {
    try {
      final refreshToken = _storageService.getRefreshToken();
      if (refreshToken != null && refreshToken.isNotEmpty) {
        await _apiClient.post(
          ApiEndpoints.logout,
          body: {'refresh_token': refreshToken},
        );
      }
    } catch (_) {
      // Best-effort remote logout; always clear local session
    } finally {
      await _storageService.clearSession();
    }
  }
}
