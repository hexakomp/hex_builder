import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hex_erp/core/network/api_client.dart';
import 'package:hex_erp/core/services/storage_service.dart';
import 'package:hex_erp/features/auth/auth.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late StorageService storageService;
  late ProviderContainer container;
  late AuthNotifier authNotifier;

  MockClient buildMockClient({bool failLogin = false}) {
    return MockClient((request) async {
      // Verify X-Company-ID header is always injected
      expect(request.headers['X-Company-ID'], equals('demo-company'));

      if (request.url.path.endsWith('/auth/login') ||
          request.url.path.endsWith('/auth/login/pin')) {
        if (failLogin) {
          return http.Response(
            jsonEncode({'detail': 'Invalid credentials'}),
            401,
          );
        }
        return http.Response(
          jsonEncode({
            'access_token': 'mock-access-token',
            'refresh_token': 'mock-refresh-token',
            'token_type': 'bearer',
          }),
          200,
        );
      }

      if (request.url.path.endsWith('/users/me')) {
        expect(
          request.headers['Authorization'],
          equals('Bearer mock-access-token'),
        );
        return http.Response(
          jsonEncode({
            'id': 1,
            'user_id': 'admin',
            'full_name': 'Demo Admin',
            'role': 'admin',
            'is_active': true,
            'is_superuser': true,
          }),
          200,
        );
      }

      if (request.url.path.endsWith('/auth/signup')) {
        return http.Response(
          jsonEncode({
            'user': {
              'id': 2,
              'user_id': 'jane',
              'full_name': 'Jane Doe',
              'role': 'staff',
            },
            'token': {
              'access_token': 'signup-token',
              'refresh_token': 'signup-refresh',
            },
          }),
          201,
        );
      }

      if (request.url.path.endsWith('/auth/logout')) {
        return http.Response('', 204);
      }

      return http.Response('Not Found', 404);
    });
  }

  Future<void> setupWithClient(MockClient client) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    storageService = StorageService.withPrefs(prefs);

    final apiClient = ApiClient(
      baseUrl: 'http://localhost:8000/api/v1',
      client: client,
    );
    final authRepository = AuthRepository(
      storageService: storageService,
      apiClient: apiClient,
    );

    container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(authRepository),
      ],
    );
    authNotifier = container.read(authProvider.notifier);
  }

  tearDown(() {
    container.dispose();
  });

  group('AuthNotifier FastAPI Tests', () {
    test('Initial unauthenticated state', () async {
      await setupWithClient(buildMockClient());
      final state = container.read(authProvider);
      expect(state.isAuthenticated, isFalse);
      expect(state.currentUser, isNull);
    });

    test('Password login fetches /auth/login and /users/me', () async {
      await setupWithClient(buildMockClient());
      final ok = await authNotifier.login('admin', 'admin123');
      expect(ok, isTrue);

      final state = container.read(authProvider);
      expect(state.isAuthenticated, isTrue);
      expect(state.currentUser?.userId, equals('admin'));
      expect(state.currentUser?.name, equals('Demo Admin'));
      expect(state.currentUser?.role, equals('admin'));
      expect(storageService.getAuthToken(), equals('mock-access-token'));
    });

    test('PIN login fetches /auth/login/pin and /users/me', () async {
      await setupWithClient(buildMockClient());
      final ok = await authNotifier.login('admin', '1234', isPin: true);
      expect(ok, isTrue);
      expect(container.read(authProvider).isAuthenticated, isTrue);
    });

    test('Invalid credentials returns false and sets errorMessage', () async {
      await setupWithClient(buildMockClient(failLogin: true));
      final ok = await authNotifier.login('admin', 'wrong');
      expect(ok, isFalse);
      expect(container.read(authProvider).errorMessage,
          contains('Invalid credentials'));
      expect(container.read(authProvider).isAuthenticated, isFalse);
    });

    test('Logout clears session and user state', () async {
      await setupWithClient(buildMockClient());
      await authNotifier.login('admin', 'admin123');
      expect(container.read(authProvider).isAuthenticated, isTrue);

      await authNotifier.logout();
      expect(container.read(authProvider).isAuthenticated, isFalse);
      expect(storageService.getAuthToken(), isNull);
    });
  });
}
