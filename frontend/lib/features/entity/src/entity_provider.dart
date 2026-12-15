import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hex_erp/core/network/api_exception.dart';
import 'models/entity_model.dart';
import 'services/entity_repository.dart';
import 'services/sqlite_entity_repository.dart';

/// Immutable state model representing Entity list and filtering state.
class EntityState {
  final List<EntityModel> entities;
  final EntityModel? selectedEntity;
  final bool isLoading;
  final String? errorMessage;
  final String? selectedCategory;
  final String searchQuery;

  const EntityState({
    this.entities = const [],
    this.selectedEntity,
    this.isLoading = false,
    this.errorMessage,
    this.selectedCategory,
    this.searchQuery = '',
  });

  EntityState copyWith({
    List<EntityModel>? entities,
    EntityModel? selectedEntity,
    bool? isLoading,
    String? errorMessage,
    String? selectedCategory,
    String? searchQuery,
    bool clearError = false,
    bool clearSelected = false,
    bool clearCategory = false,
  }) {
    return EntityState(
      entities: entities ?? this.entities,
      selectedEntity: clearSelected ? null : (selectedEntity ?? this.selectedEntity),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      selectedCategory: clearCategory ? null : (selectedCategory ?? this.selectedCategory),
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }
}

/// StateNotifier managing Entity CRUD state and filtering.
class EntityNotifier extends StateNotifier<EntityState> {
  final IEntityRepository _repository;

  EntityNotifier({IEntityRepository? repository})
      : _repository = repository ?? EntityRepository(),
        super(const EntityState());

  List<EntityModel> get entities => state.entities;
  EntityModel? get selectedEntity => state.selectedEntity;
  bool get isLoading => state.isLoading;
  String? get errorMessage => state.errorMessage;
  String? get selectedCategory => state.selectedCategory;
  String get searchQuery => state.searchQuery;

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
    fetchEntities();
  }

  void setCategoryFilter(String? category) {
    state = state.copyWith(
      selectedCategory: category,
      clearCategory: category == null || category == 'All',
    );
    fetchEntities();
  }

  void clearFilters() {
    state = state.copyWith(
      searchQuery: '',
      clearCategory: true,
      clearError: true,
    );
    fetchEntities();
  }

  void selectEntity(EntityModel? entity) {
    state = state.copyWith(
      selectedEntity: entity,
      clearSelected: entity == null,
    );
  }

  Future<void> fetchEntities() async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final items = await _repository.fetchList(
        category: state.selectedCategory,
        searchQuery: state.searchQuery.isEmpty ? null : state.searchQuery,
      );
      state = state.copyWith(
        entities: items,
        isLoading: false,
        clearError: true,
      );
    } on ApiException catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.message,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load entities: $e',
      );
    }
  }

  Future<EntityModel?> getEntityById(String id) async {
    try {
      final entity = await _repository.getById(id);
      return entity;
    } on ApiException catch (e) {
      state = state.copyWith(errorMessage: e.message);
      return null;
    } catch (e) {
      state = state.copyWith(errorMessage: 'Failed to fetch entity details: $e');
      return null;
    }
  }

  Future<bool> createEntity(EntityModel entity) async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final created = await _repository.create(entity);
      state = state.copyWith(
        entities: [created, ...state.entities],
        isLoading: false,
        clearError: true,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.message,
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to create entity: $e',
      );
      return false;
    }
  }

  Future<bool> updateEntity(EntityModel entity) async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final updated = await _repository.update(entity);
      final updatedList = state.entities.map((e) => e.id == updated.id ? updated : e).toList();
      state = state.copyWith(
        entities: updatedList,
        selectedEntity: state.selectedEntity?.id == updated.id ? updated : state.selectedEntity,
        isLoading: false,
        clearError: true,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.message,
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to update entity: $e',
      );
      return false;
    }
  }

  Future<bool> deleteEntity(String id) async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      await _repository.delete(id);
      final updatedList = state.entities.where((e) => e.id != id).toList();
      final isSelected = state.selectedEntity?.id == id;

      state = state.copyWith(
        entities: updatedList,
        selectedEntity: isSelected ? null : state.selectedEntity,
        clearSelected: isSelected,
        isLoading: false,
        clearError: true,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.message,
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to delete entity: $e',
      );
      return false;
    }
  }
}

/// Provider for EntityRepository.
final entityRepositoryProvider = Provider<IEntityRepository>((ref) => EntityRepository());

/// StateNotifierProvider for entity state.
final entityProvider = StateNotifierProvider<EntityNotifier, EntityState>((ref) {
  final repository = ref.watch(entityRepositoryProvider);
  return EntityNotifier(repository: repository);
});
