import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../entity/entity.dart';

/// Immutable state model representing dashboard metrics.
class DashboardState {
  final int totalEntities;
  final int activeEntities;
  final int archivedEntities;
  final bool isLoading;

  const DashboardState({
    this.totalEntities = 0,
    this.activeEntities = 0,
    this.archivedEntities = 0,
    this.isLoading = false,
  });

  DashboardState copyWith({
    int? totalEntities,
    int? activeEntities,
    int? archivedEntities,
    bool? isLoading,
  }) {
    return DashboardState(
      totalEntities: totalEntities ?? this.totalEntities,
      activeEntities: activeEntities ?? this.activeEntities,
      archivedEntities: archivedEntities ?? this.archivedEntities,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

/// StateNotifier managing dashboard metrics and counters.
class DashboardNotifier extends StateNotifier<DashboardState> {
  final IEntityRepository _entityRepository;

  DashboardNotifier({required IEntityRepository entityRepository})
      : _entityRepository = entityRepository,
        super(const DashboardState());

  int get totalEntities => state.totalEntities;
  int get activeEntities => state.activeEntities;
  int get archivedEntities => state.archivedEntities;
  bool get isLoading => state.isLoading;

  Future<void> loadDashboardMetrics() async {
    state = state.copyWith(isLoading: true);

    try {
      final all = await _entityRepository.fetchList();
      state = state.copyWith(
        totalEntities: all.length,
        activeEntities: all.where((e) => e.entityStatus == EntityStatus.active).length,
        archivedEntities: all.where((e) => e.entityStatus == EntityStatus.archived).length,
        isLoading: false,
      );
    } catch (_) {
      state = state.copyWith(isLoading: false);
    }
  }
}

/// StateNotifierProvider for dashboard state.
final dashboardProvider = StateNotifierProvider<DashboardNotifier, DashboardState>((ref) {
  final repository = ref.watch(entityRepositoryProvider);
  return DashboardNotifier(entityRepository: repository);
});
