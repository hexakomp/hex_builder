import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';

/// Storage service persisting sensitive tokens in [FlutterSecureStorage] and
/// non-sensitive settings in [SharedPreferences], with an in-memory token cache
/// hydrated at startup for synchronous access.
class StorageService {
  static StorageService? _instance;
  final SharedPreferences _prefs;
  final FlutterSecureStorage _secureStorage;

  String? _authToken;
  String? _refreshToken;
  String? _masterAuthToken;

  static const String _keyToken = 'auth_token';
  static const String _keyRefreshToken = 'refresh_token';
  static const String _keyMasterToken = 'master_auth_token';
  static const String _keyUser = 'auth_user_json';
  static const String _keyCompanyId = 'company_id';
  static const String _keyDarkMode = 'is_dark_mode';

  static const FlutterSecureStorage _defaultSecureStorage =
      FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  StorageService._(
    this._prefs, {
    FlutterSecureStorage? secureStorage,
  }) : _secureStorage = secureStorage ?? _defaultSecureStorage;

  /// Initializes and provides the singleton instance, migrating any legacy
  /// plaintext tokens from [SharedPreferences] into [FlutterSecureStorage].
  static Future<StorageService> init({
    FlutterSecureStorage? secureStorage,
  }) async {
    if (_instance == null) {
      final prefs = await SharedPreferences.getInstance();
      final service = StorageService._(prefs, secureStorage: secureStorage);
      await service._migrateAndHydrateTokens();
      _instance = service;
    }
    return _instance!;
  }

  /// Direct constructor with existing [SharedPreferences] instance (useful for testing).
  factory StorageService.withPrefs(
    SharedPreferences prefs, {
    FlutterSecureStorage? secureStorage,
  }) {
    final service = StorageService._(prefs, secureStorage: secureStorage);
    _instance = service;
    return service;
  }

  /// Resets the singleton instance for unit tests.
  @visibleForTesting
  static void resetForTest() {
    _instance = null;
  }

  static StorageService get instance {
    if (_instance == null) {
      throw StateError(
        'StorageService has not been initialized. Call StorageService.init() first.',
      );
    }
    return _instance!;
  }

  Future<void> _migrateAndHydrateTokens() async {
    _authToken = await _migrateOrReadToken(_keyToken);
    _refreshToken = await _migrateOrReadToken(_keyRefreshToken);
    _masterAuthToken = await _migrateOrReadToken(_keyMasterToken);
  }

  Future<String?> _migrateOrReadToken(String key) async {
    String? secureValue = await _readSecure(key);
    if (_prefs.containsKey(key)) {
      final legacyValue = _prefs.getString(key);
      if (legacyValue != null &&
          legacyValue.isNotEmpty &&
          (secureValue == null || secureValue.isEmpty)) {
        await _writeSecure(key, legacyValue);
        secureValue = legacyValue;
      }
      await _prefs.remove(key);
    }
    return secureValue;
  }

  Future<String?> _readSecure(String key) async {
    try {
      return await _secureStorage.read(key: key);
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeSecure(String key, String value) async {
    try {
      await _secureStorage.write(key: key, value: value);
    } catch (_) {
      // Fallback to in-memory cache only if platform secure storage is unavailable.
    }
  }

  Future<void> _deleteSecure(String key) async {
    try {
      await _secureStorage.delete(key: key);
    } catch (_) {
      // Ignore platform channel errors in environments without secure storage.
    }
  }

  /// Auth token methods
  String? getAuthToken() => _authToken;

  Future<bool> setAuthToken(String token) async {
    _authToken = token;
    await _writeSecure(_keyToken, token);
    return true;
  }

  Future<bool> removeAuthToken() async {
    _authToken = null;
    await _deleteSecure(_keyToken);
    return true;
  }

  /// Refresh token methods
  String? getRefreshToken() => _refreshToken;

  Future<bool> setRefreshToken(String token) async {
    _refreshToken = token;
    await _writeSecure(_keyRefreshToken, token);
    return true;
  }

  Future<bool> removeRefreshToken() async {
    _refreshToken = null;
    await _deleteSecure(_keyRefreshToken);
    return true;
  }

  /// Master JWT token methods (Hexadmin portal)
  String? getMasterAuthToken() => _masterAuthToken;

  Future<bool> setMasterAuthToken(String token) async {
    _masterAuthToken = token;
    await _writeSecure(_keyMasterToken, token);
    return true;
  }

  Future<bool> removeMasterAuthToken() async {
    _masterAuthToken = null;
    await _deleteSecure(_keyMasterToken);
    return true;
  }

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

  /// Generic string/int/bool helpers (non-sensitive preferences)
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

  /// Clears all preferences and secure tokens
  Future<bool> clearAll() async {
    await removeAuthToken();
    await removeRefreshToken();
    await removeMasterAuthToken();
    return _prefs.clear();
  }
}
