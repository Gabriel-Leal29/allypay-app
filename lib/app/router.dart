import 'package:go_router/go_router.dart';

import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/grupos/presentation/grupos_screen.dart';
import '../features/perfil/presentation/perfil_screen.dart';
import '../widgets/scaffold_with_nav_bar.dart';

abstract final class AppRoutes {
  static const inicio = 'inicio';
  static const grupos = 'grupos';
  static const perfil = 'perfil';
}

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: [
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
