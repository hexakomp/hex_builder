import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_config.dart';
import '../network/api_client.dart';
import '../services/database_service.dart';
import '../services/storage_service.dart';

/// Provider for DatabaseService instance.
final databaseServiceProvider = Provider<DatabaseService>((ref) {
  return DatabaseService.instance;
});

/// Provider for StorageService instance.
final storageServiceProvider = Provider<StorageService>((ref) {
  return StorageService.instance;
});

/// Provider for ApiClient instance.
final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    baseUrl: AppConfig.apiBaseUrl,
    timeout: AppConfig.apiTimeout,
  );
});
