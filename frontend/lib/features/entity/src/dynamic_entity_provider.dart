import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hex_erp/core/di/core_providers.dart';
import 'models/dynamic_record.dart';
import 'services/dynamic_entity_repository.dart';

final dynamicEntityRepositoryProvider =
    Provider<DynamicEntityRepository>((ref) {
  return DynamicEntityRepository(apiClient: ref.watch(apiClientProvider));
});

/// StateNotifier managing dynamic records for a specific entity code,
/// supporting search queries and optimistic Kanban/form patches.
class DynamicRecordsNotifier
    extends StateNotifier<AsyncValue<List<DynamicRecord>>> {
  final DynamicEntityRepository _repository;
  final String entityCode;
  String _lastSearch = '';

  DynamicRecordsNotifier({
    required DynamicEntityRepository repository,
    required this.entityCode,
  })  : _repository = repository,
        super(const AsyncValue.loading()) {
    load();
  }

  Future<void> load({String? search}) async {
    if (search != null) {
      _lastSearch = search;
    }
    state = const AsyncValue.loading();
    try {
      final result = await _repository.queryRecords(
        entityCode,
        search: _lastSearch,
      );
      state = AsyncValue.data(result.items);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<DynamicRecord> createRecord(Map<String, dynamic> payload) async {
    final created = await _repository.createRecord(entityCode, payload);
    final current = state.valueOrNull ?? [];
    state = AsyncValue.data([created, ...current]);
    return created;
  }

  Future<DynamicRecord> patchRecord(
    int recordId,
    Map<String, dynamic> patchPayload,
  ) async {
    final updated =
        await _repository.patchRecord(entityCode, recordId, patchPayload);
    final current = state.valueOrNull ?? [];
    state = AsyncValue.data([
      for (final item in current)
        if (item.id == recordId) updated else item,
    ]);
    return updated;
  }

  Future<void> deleteRecord(int recordId) async {
    await _repository.deleteRecord(entityCode, recordId);
    final current = state.valueOrNull ?? [];
    state = AsyncValue.data([
      for (final item in current)
        if (item.id != recordId) item,
    ]);
  }

  /// Optimistically updates record data in UI and fires PATCH to backend.
  /// Reverts to previous state if the API call fails.
  Future<void> optimisticPatch(
    int recordId,
    Map<String, dynamic> patchPayload,
  ) async {
    final previous = state.valueOrNull;
    if (previous == null) return;

    state = AsyncValue.data([
      for (final item in previous)
        if (item.id == recordId)
          item.copyWith(data: {...item.data, ...patchPayload})
        else
          item,
    ]);

    try {
      final updated =
          await _repository.patchRecord(entityCode, recordId, patchPayload);
      final current = state.valueOrNull ?? [];
      state = AsyncValue.data([
        for (final item in current)
          if (item.id == recordId) updated else item,
      ]);
    } catch (e) {
      state = AsyncValue.data(previous);
      rethrow;
    }
  }
}

final dynamicRecordsProvider = StateNotifierProvider.family<
    DynamicRecordsNotifier, AsyncValue<List<DynamicRecord>>, String>(
  (ref, entityCode) {
    final repo = ref.watch(dynamicEntityRepositoryProvider);
    return DynamicRecordsNotifier(
      repository: repo,
      entityCode: entityCode,
    );
  },
);
