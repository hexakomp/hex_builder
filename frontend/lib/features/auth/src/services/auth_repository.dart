import '../models/login_request.dart';
import '../models/user_model.dart';

/// Contract for authentication operations.
/// Implement this interface to swap between local SQLite, remote API, or mock backends.
abstract class IAuthRepository {
  /// Authenticates a user by email and password.
  Future<UserModel> login(LoginRequest request);

  /// Registers a new user account.
  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
  });

  /// Restores cached user session from persistent storage.
  UserModel? getCurrentUser();

  /// Clears the current user session (logout).
  Future<void> logout();
}
