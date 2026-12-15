import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'core/config/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';
import 'core/widgets/app_shell.dart';
import 'features/auth/auth.dart';
import 'features/dashboard/dashboard.dart';
import 'features/entity/entity.dart';
import 'features/master/master.dart';
import 'features/modules/modules.dart';

/// Root Application Widget.
class HexApp extends ConsumerWidget {
  const HexApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: AppStrings.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: ref.watch(routerProvider),
    );
  }
}

/// Provides the [GoRouter] instance wired to Riverpod company + master auth state.
final routerProvider = Provider<GoRouter>((ref) {
  final authListenable = _AuthListenable(ref);
  ref.onDispose(authListenable.dispose);

  return GoRouter(
    navigatorKey: AppRouter.rootNavigatorKey,
    initialLocation: '/dashboard',
    refreshListenable: authListenable,
    redirect: (BuildContext context, GoRouterState state) {
      final loc = state.matchedLocation;

      // Master Control Plane routes
      if (loc.startsWith('/master')) {
        final isMasterAuth = ref.read(masterAuthProvider).isAuthenticated;
        if (!isMasterAuth && loc != '/master/login') return '/master/login';
        if (isMasterAuth && loc == '/master/login') return '/master';
        return null;
      }

      // Company routes
      final isAuthenticated = ref.read(authProvider).isAuthenticated;
      final isAuthRoute = loc == '/login' || loc == '/register';

      if (!isAuthenticated && !isAuthRoute) return '/login';
      if (isAuthenticated && isAuthRoute) return '/dashboard';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/master/login',
        builder: (context, state) => const MasterLoginScreen(),
      ),
      GoRoute(
        path: '/master',
        builder: (context, state) => const MasterDashboardScreen(),
      ),
      ShellRoute(
        navigatorKey: AppRouter.shellNavigatorKey,
        builder: (context, state, child) {
          return AppShell(
            currentLocation: state.matchedLocation,
            child: child,
          );
        },
        routes: [
          GoRoute(
            path: '/dashboard',
            builder: (context, state) => const DashboardScreen(),
          ),
          GoRoute(
            path: '/modules',
            builder: (context, state) => const ModulesScreen(),
          ),
          GoRoute(
            path: '/app/:entity',
            builder: (context, state) {
              final entityCode = state.pathParameters['entity']!;
              return DynamicListScreen(entityCode: entityCode);
            },
            routes: [
              GoRoute(
                path: 'kanban',
                builder: (context, state) {
                  final entityCode = state.pathParameters['entity']!;
                  return DynamicKanbanScreen(entityCode: entityCode);
                },
              ),
              GoRoute(
                path: 'new',
                builder: (context, state) {
                  final entityCode = state.pathParameters['entity']!;
                  final extra = state.extra as Map<String, dynamic>?;
                  final prefill = extra != null && extra['prefill'] is Map
                      ? (extra['prefill'] as Map).cast<String, dynamic>()
                      : extra;
                  return DynamicFormScreen(
                    entityCode: entityCode,
                    initialPrefill: prefill,
                    initialMessage: extra?['message']?.toString(),
                  );
                },
              ),
              GoRoute(
                path: ':id',
                builder: (context, state) {
                  final entityCode = state.pathParameters['entity']!;
                  final id = int.tryParse(state.pathParameters['id'] ?? '');
                  final extra = state.extra as Map<String, dynamic>?;
                  return DynamicFormScreen(
                    entityCode: entityCode,
                    recordId: id,
                    initialRecord: extra?['record'] as DynamicRecord?,
                  );
                },
              ),
            ],
          ),
          GoRoute(
            path: '/entities',
            builder: (context, state) => const EntityListScreen(),
            routes: [
              GoRoute(
                path: 'create',
                builder: (context, state) => const EntityFormScreen(),
              ),
              GoRoute(
                path: 'edit/:id',
                builder: (context, state) {
                  final id = state.pathParameters['id'];
                  return EntityFormScreen(entityId: id);
                },
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

/// Holds shared [GlobalKey]s for navigator access.
class AppRouter {
  AppRouter._();

  static final GlobalKey<NavigatorState> rootNavigatorKey =
      GlobalKey<NavigatorState>();
  static final GlobalKey<NavigatorState> shellNavigatorKey =
      GlobalKey<NavigatorState>();
}

class _AuthListenable extends ChangeNotifier {
  _AuthListenable(Ref ref) {
    _companySub = ref.listen<AuthState>(
      authProvider,
      (_, __) => notifyListeners(),
    );
    _masterSub = ref.listen<MasterAuthState>(
      masterAuthProvider,
      (_, __) => notifyListeners(),
    );
  }

  late final ProviderSubscription<AuthState> _companySub;
  late final ProviderSubscription<MasterAuthState> _masterSub;

  @override
  void dispose() {
    _companySub.close();
    _masterSub.close();
    super.dispose();
  }
}
