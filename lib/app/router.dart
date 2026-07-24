import 'package:go_router/go_router.dart';

import '../features/auth/presentation/auth_provider.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/register_screen.dart';
import '../features/auth/presentation/splash_screen.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/grupos/presentation/grupos_screen.dart';
import '../features/perfil/presentation/perfil_screen.dart';
import '../widgets/scaffold_with_nav_bar.dart';

abstract final class AppRoutes {
  static const splash = 'splash';
  static const splashPath = '/splash';
  static const login = 'login';
  static const loginPath = '/login';
  static const registro = 'registro';
  static const registroPath = '/registro';

  static const inicio = 'inicio';
  static const grupos = 'grupos';
  static const perfil = 'perfil';
}

/// Router do app. O redirect depende do [AuthProvider]: `refreshListenable`
/// reavalia as rotas sempre que o status de auth muda (login, logout, refresh
/// que expirou).
GoRouter createRouter(AuthProvider auth) {
  return GoRouter(
    initialLocation: '/',
    refreshListenable: auth,
    redirect: (context, state) {
      final status = auth.status;
      final local = state.matchedLocation;
      final noSplash = local == AppRoutes.splashPath;
      final noLogin = local == AppRoutes.loginPath;
      final noRegistro = local == AppRoutes.registroPath;

      switch (status) {
        // Ainda decidindo no start: fica no splash.
        case AuthStatus.unknown:
          return noSplash ? null : AppRoutes.splashPath;
        // Sem sessão: só login e registro são destinos válidos.
        case AuthStatus.unauthenticated:
          return (noLogin || noRegistro) ? null : AppRoutes.loginPath;
        // Logado: tira das telas de entrada e leva pro app.
        case AuthStatus.authenticated:
          return (noSplash || noLogin || noRegistro) ? '/' : null;
      }
    },
    routes: [
      GoRoute(
        path: AppRoutes.splashPath,
        name: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.loginPath,
        name: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.registroPath,
        name: AppRoutes.registro,
        builder: (context, state) => const RegisterScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            ScaffoldWithNavBar(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                name: AppRoutes.inicio,
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/grupos',
                name: AppRoutes.grupos,
                builder: (context, state) => const GruposScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/perfil',
                name: AppRoutes.perfil,
                builder: (context, state) => const PerfilScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
