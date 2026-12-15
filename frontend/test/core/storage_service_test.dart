import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hex_erp/core/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late StorageService storageService;
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    storageService = StorageService.withPrefs(prefs);
  });

  group('StorageService Tests', () {
    test('Token management stores in secure storage, not SharedPreferences',
        () async {
      expect(storageService.getAuthToken(), isNull);
      expect(storageService.getRefreshToken(), isNull);
      expect(storageService.getMasterAuthToken(), isNull);

      await storageService.setAuthToken('test-token-12345');
      await storageService.setRefreshToken('test-refresh-12345');
      await storageService.setMasterAuthToken('test-master-12345');

      expect(storageService.getAuthToken(), equals('test-token-12345'));
      expect(storageService.getRefreshToken(), equals('test-refresh-12345'));
      expect(storageService.getMasterAuthToken(), equals('test-master-12345'));

      expect(prefs.getString('auth_token'), isNull);
      expect(prefs.getString('refresh_token'), isNull);
      expect(prefs.getString('master_auth_token'), isNull);

      await storageService.removeAuthToken();
      await storageService.removeRefreshToken();
      await storageService.removeMasterAuthToken();

      expect(storageService.getAuthToken(), isNull);
      expect(storageService.getRefreshToken(), isNull);
      expect(storageService.getMasterAuthToken(), isNull);
    });

    test('Migrates legacy tokens from SharedPreferences on init', () async {
      StorageService.resetForTest();
      SharedPreferences.setMockInitialValues({
        'auth_token': 'legacy-access',
        'refresh_token': 'legacy-refresh',
        'master_auth_token': 'legacy-master',
        'company_id': 'acme',
      });
      FlutterSecureStorage.setMockInitialValues({});

      final migrated = await StorageService.init();
      final freshPrefs = await SharedPreferences.getInstance();
      const secureStorage = FlutterSecureStorage();

      expect(migrated.getAuthToken(), equals('legacy-access'));
      expect(migrated.getRefreshToken(), equals('legacy-refresh'));
      expect(migrated.getMasterAuthToken(), equals('legacy-master'));
      expect(migrated.getCompanyId(), equals('acme'));

      expect(freshPrefs.getString('auth_token'), isNull);
      expect(freshPrefs.getString('refresh_token'), isNull);
      expect(freshPrefs.getString('master_auth_token'), isNull);

      expect(await secureStorage.read(key: 'auth_token'), equals('legacy-access'));
      expect(await secureStorage.read(key: 'refresh_token'), equals('legacy-refresh'));
      expect(await secureStorage.read(key: 'master_auth_token'), equals('legacy-master'));
    });

    test('User data persistence', () async {
      const userJson =
          '{"id":"user-1","name":"Tester","email":"test@example.com"}';
      expect(storageService.getUserData(), isNull);

      await storageService.setUserData(userJson);
      expect(storageService.getUserData(), equals(userJson));

      await storageService.removeUserData();
      expect(storageService.getUserData(), isNull);
    });

    test('Dark mode preference', () async {
      expect(storageService.isDarkMode(), isNull);

      await storageService.setDarkMode(true);
      expect(storageService.isDarkMode(), isTrue);

      await storageService.setDarkMode(false);
      expect(storageService.isDarkMode(), isFalse);
    });

    test('Clear session removes tokens and user data', () async {
      await storageService.setAuthToken('my-token');
      await storageService.setRefreshToken('my-refresh');
      await storageService.setUserData('{"id":"1"}');

      expect(storageService.getAuthToken(), isNotNull);
      expect(storageService.getRefreshToken(), isNotNull);
      expect(storageService.getUserData(), isNotNull);

      await storageService.clearSession();

      expect(storageService.getAuthToken(), isNull);
      expect(storageService.getRefreshToken(), isNull);
      expect(storageService.getUserData(), isNull);
    });

    test('Clear master session removes master token', () async {
      await storageService.setMasterAuthToken('master-token');
      expect(storageService.getMasterAuthToken(), equals('master-token'));

      await storageService.clearMasterSession();
      expect(storageService.getMasterAuthToken(), isNull);
    });
  });
}
