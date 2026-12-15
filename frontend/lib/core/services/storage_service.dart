import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';

/// Storage service wrapping [SharedPreferences] for persistent key-value data.
class StorageService {
  static StorageService? _instance;
  final SharedPreferences _prefs;

  static const String _keyToken = 'auth_token';
  static const String _keyRefreshToken = 'refresh_token';
  static const String _keyMasterToken = 'master_auth_token';
  static const String _keyUser = 'auth_user_json';
  static const String _keyCompanyId = 'company_id';
  static const String _keyDarkMode = 'is_dark_mode';

  StorageService._(this._prefs);

  /// Initializes and provides the singleton instance.
  static Future<StorageService> init() async {
    if (_instance == null) {
      final prefs = await SharedPreferences.getInstance();
      _instance = StorageService._(prefs);
    }
    return _instance!;
  }

  /// Direct constructor with existing [SharedPreferences] instance (useful for testing).
  factory StorageService.withPrefs(SharedPreferences prefs) {
    _instance = StorageService._(prefs);
    return _instance!;
  }

  static StorageService get instance {
    if (_instance == null) {
      throw StateError('StorageService has not been initialized. Call StorageService.init() first.');
    }
    return _instance!;
  }

  /// Auth token methods
  String? getAuthToken() => _prefs.getString(_keyToken);

  Future<bool> setAuthToken(String token) => _prefs.setString(_keyToken, token);

  Future<bool> removeAuthToken() => _prefs.remove(_keyToken);

  /// Refresh token methods
  String? getRefreshToken() => _prefs.getString(_keyRefreshToken);

  Future<bool> setRefreshToken(String token) =>
      _prefs.setString(_keyRefreshToken, token);

  Future<bool> removeRefreshToken() => _prefs.remove(_keyRefreshToken);

  /// Master JWT token methods (Hexadmin portal)
  String? getMasterAuthToken() => _prefs.getString(_keyMasterToken);

  Future<bool> setMasterAuthToken(String token) =>
      _prefs.setString(_keyMasterToken, token);

  Future<bool> removeMasterAuthToken() => _prefs.remove(_keyMasterToken);

  /// Company ID methods
  String getCompanyId() =>
      _prefs.getString(_keyCompanyId) ?? AppConfig.defaultCompanyId;

  Future<bool> setCompanyId(String companyId) =>
      _prefs.setString(_keyCompanyId, companyId);

  Future<bool> removeCompanyId() => _prefs.remove(_keyCompanyId);

  /// User JSON cache methods
  String? getUserData() => _prefs.getString(_keyUser);

  Future<bool> setUserData(String userJson) => _prefs.setString(_keyUser, userJson);

  Future<bool> removeUserData() => _prefs.remove(_keyUser);

  /// Theme mode preferences
  bool? isDarkMode() => _prefs.getBool(_keyDarkMode);

  Future<bool> setDarkMode(bool isDark) => _prefs.setBool(_keyDarkMode, isDark);

  /// Generic string/int/bool helpers
  String? getString(String key) => _prefs.getString(key);
  Future<bool> setString(String key, String value) => _prefs.setString(key, value);

  int? getInt(String key) => _prefs.getInt(key);
  Future<bool> setInt(String key, int value) => _prefs.setInt(key, value);

  bool? getBool(String key) => _prefs.getBool(key);
  Future<bool> setBool(String key, bool value) => _prefs.setBool(key, value);

  Future<bool> remove(String key) => _prefs.remove(key);

  /// Clears company user session
  Future<bool> clearSession() async {
    await removeAuthToken();
    await removeRefreshToken();
    await removeUserData();
    return true;
  }

  /// Clears Hexadmin master session
  Future<bool> clearMasterSession() async {
    await removeMasterAuthToken();
    return true;
  }

  /// Clears all preferences
  Future<bool> clearAll() => _prefs.clear();
}
