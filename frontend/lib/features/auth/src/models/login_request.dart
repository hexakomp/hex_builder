/// DTO encapsulation for login credentials (supports Password and PIN modes).
class LoginRequest {
  final String userId;
  final String password;
  final bool isPin;

  const LoginRequest({
    required this.userId,
    required this.password,
    this.isPin = false,
  });

  /// Backward-compatible getter for email-style callers.
  String get email => userId;

  Map<String, dynamic> toJson() => isPin
      ? {
          'user_id': userId.trim(),
          'pin': password,
        }
      : {
          'user_id': userId.trim(),
          'password': password,
        };
}
