import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hex_erp/core/di/core_providers.dart';
import 'package:hex_erp/features/auth/auth.dart';
import 'models/metadata_models.dart';
import 'services/metadata_repository.dart';

final metadataRepositoryProvider = Provider<MetadataRepository>((ref) {
  return MetadataRepository(apiClient: ref.watch(apiClientProvider));
});

/// Fetches unlocked modules and entities from GET /api/v1/bootstrap on login.
final bootstrapProvider = FutureProvider<BootstrapData>((ref) async {
  final authState = ref.watch(authProvider);
  if (!authState.isAuthenticated) {
    return BootstrapData.empty();
  }
  final repo = ref.watch(metadataRepositoryProvider);
  return repo.fetchBootstrap();
});

typedef ViewConfigKey = ({String entityCode, String viewType});

/// Fetches SysView config + ordered SysField list for an entity & view type.
final viewConfigProvider =
    FutureProvider.family<ViewConfig, ViewConfigKey>((ref, key) async {
  final repo = ref.watch(metadataRepositoryProvider);
  return repo.fetchViewConfig(key.entityCode, key.viewType);
});
