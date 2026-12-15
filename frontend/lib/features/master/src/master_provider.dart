import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hex_erp/core/di/core_providers.dart';
import 'package:hex_erp/core/network/api_exception.dart';
import 'package:hex_erp/core/services/storage_service.dart';
import 'master_models.dart';
import 'master_repository.dart';

final masterRepositoryProvider = Provider<MasterRepository>((ref) {
  return MasterRepository(apiClient: ref.watch(apiClientProvider));
});

class MasterAuthState {
  final bool isAuthenticated;
  final bool isLoading;
  final String? errorMessage;

  const MasterAuthState({
    this.isAuthenticated = false,
    this.isLoading = false,
    this.errorMessage,
  });

  MasterAuthState copyWith({
    bool? isAuthenticated,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return MasterAuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class MasterAuthNotifier extends StateNotifier<MasterAuthState> {
  final MasterRepository _repository;

  MasterAuthNotifier(this._repository) : super(const MasterAuthState()) {
    _checkSession();
  }

  void _checkSession() {
    try {
      final token = StorageService.instance.getMasterAuthToken();
      if (token != null && token.isNotEmpty) {
        state = state.copyWith(isAuthenticated: true);
      }
    } catch (_) {}
  }

  Future<bool> login(String userId, String password) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repository.login(userId, password);
      state = state.copyWith(isAuthenticated: true, isLoading: false);
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Master login failed: $e',
      );
      return false;
    }
  }

  Future<void> logout() async {
    await _repository.logout();
    state = const MasterAuthState(isAuthenticated: false);
  }
}

final masterAuthProvider =
    StateNotifierProvider<MasterAuthNotifier, MasterAuthState>((ref) {
  return MasterAuthNotifier(ref.watch(masterRepositoryProvider));
});

final masterCompaniesProvider =
    FutureProvider<List<MasterCompany>>((ref) async {
  final auth = ref.watch(masterAuthProvider);
  if (!auth.isAuthenticated) return const [];
  return ref.watch(masterRepositoryProvider).fetchCompanies();
});

final masterAiInstructionProvider = FutureProvider<String>((ref) async {
  final auth = ref.watch(masterAuthProvider);
  if (!auth.isAuthenticated) return '';
  return ref.watch(masterRepositoryProvider).fetchAiInstruction();
});

