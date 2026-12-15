import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hex_erp/core/di/core_providers.dart';
import 'package:hex_erp/core/network/api_exception.dart';
import 'models/login_request.dart';
import 'models/user_model.dart';
import 'services/auth_repository.dart';
import 'services/local_auth_repository.dart';

/// Immutable state model representing authentication status.
class AuthState {
  final UserModel? currentUser;
  final bool isLoading;
  final String? errorMessage;

  const AuthState({
    this.currentUser,
    this.isLoading = false,
    this.errorMessage,
  });

  bool get isAuthenticated => currentUser != null;

  AuthState copyWith({
    UserModel? currentUser,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    bool clearUser = false,
  }) {
    return AuthState(
      currentUser: clearUser ? null : (currentUser ?? this.currentUser),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// StateNotifier managing authentication state and actions.
class AuthNotifier extends StateNotifier<AuthState> {
  final IAuthRepository _authRepository;

  AuthNotifier({IAuthRepository? authRepository})
      : _authRepository = authRepository ?? AuthRepository(),
        super(const AuthState()) {
    _init();
  }

  UserModel? get currentUser => state.currentUser;
  bool get isLoading => state.isLoading;
  String? get errorMessage => state.errorMessage;
  bool get isAuthenticated => state.isAuthenticated;

  void _init() {
    final user = _authRepository.getCurrentUser();
    state = state.copyWith(currentUser: user);
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  Future<bool> login(String userId, String password, {bool isPin = false}) async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final user = await _authRepository.login(
        LoginRequest(userId: userId, password: password, isPin: isPin),
      );
      state = state.copyWith(
        currentUser: user,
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
        errorMessage: 'An unexpected error occurred: $e',
      );
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final user = await _authRepository.register(
        name: name,
        email: email,
        password: password,
      );
      state = state.copyWith(
        currentUser: user,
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
        errorMessage: 'An unexpected error occurred: $e',
      );
      return false;
    }
  }

  Future<void> logout() async {
    await _authRepository.logout();
    state = const AuthState();
  }
}

/// Provider for AuthRepository.
final authRepositoryProvider = Provider<IAuthRepository>((ref) {
  return AuthRepository(
    apiClient: ref.watch(apiClientProvider),
    storageService: ref.watch(storageServiceProvider),
  );
});

/// StateNotifierProvider for authentication state.
final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return AuthNotifier(authRepository: repository);
});
