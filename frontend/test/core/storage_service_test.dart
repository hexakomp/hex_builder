import 'package:flutter_test/flutter_test.dart';
import 'package:hex_erp/core/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late StorageService storageService;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    storageService = StorageService.withPrefs(prefs);
  });

  group('StorageService Tests', () {
    test('Token management (set, get, remove)', () async {
      expect(storageService.getAuthToken(), isNull);

      await storageService.setAuthToken('test-token-12345');
      expect(storageService.getAuthToken(), equals('test-token-12345'));

      await storageService.removeAuthToken();
      expect(storageService.getAuthToken(), isNull);
    });

    test('User data persistence', () async {
      const userJson = '{"id":"user-1","name":"Tester","email":"test@example.com"}';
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

    test('Clear session', () async {
      await storageService.setAuthToken('my-token');
      await storageService.setUserData('{"id":"1"}');

      expect(storageService.getAuthToken(), isNotNull);
      expect(storageService.getUserData(), isNotNull);

      await storageService.clearSession();

      expect(storageService.getAuthToken(), isNull);
      expect(storageService.getUserData(), isNull);
    });
  });
}
