import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:allypay_app/providers/auth_provider.dart';
import 'package:allypay_app/providers/dashboard_provider.dart';
import 'package:allypay_app/providers/despesas_provider.dart';
import 'package:allypay_app/providers/grupo_detalhe_provider.dart';
import 'package:allypay_app/providers/grupos_provider.dart';
import 'package:allypay_app/providers/pagamentos_provider.dart';
import 'package:allypay_app/providers/resumo_provider.dart';
import 'package:allypay_app/screens/auth/login_screen.dart';
import 'package:allypay_app/screens/auth/register_screen.dart';
import 'package:allypay_app/screens/auth/splash_screen.dart';
import 'package:allypay_app/screens/dashboard/dashboard_screen.dart';
import 'package:allypay_app/screens/grupos/grupo_detalhe_screen.dart';
import 'package:allypay_app/screens/grupos/grupos_screen.dart';
import 'package:allypay_app/screens/perfil/perfil_screen.dart';
import 'package:allypay_app/service/dashboard_service.dart';
import 'package:allypay_app/service/despesa_service.dart';
import 'package:allypay_app/service/grupo_service.dart';
import 'package:allypay_app/service/pagamento_service.dart';
import 'package:allypay_app/widgets/scaffold_with_nav_bar.dart';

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

  /// Detalhe do grupo: `/grupos/:grupoId` — sub-rota da aba, para a bottom bar
  /// continuar visível.
  static const grupoDetalhe = 'grupo-detalhe';
  static const grupoIdParam = 'grupoId';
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
        // Os providers das abas vivem na casca, não em cada rota: assim uma aba
        // enxerga a outra (criar grupo precisa atualizar o dashboard) e todos
        // morrem juntos no logout, sem sobrar dado do usuário anterior.
        //
        // O `create` é preguiçoso: cada um só carrega quando a aba dele abre; o
        // `carregar()` sai daqui porque nesse instante ainda não há ouvintes.
        builder: (context, state, navigationShell) => MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (context) =>
                  DashboardProvider(context.read<DashboardService>())
                    ..carregar(),
            ),
            ChangeNotifierProvider(
              create: (context) =>
                  GruposProvider(context.read<GrupoService>())..carregar(),
            ),
          ],
          child: ScaffoldWithNavBar(navigationShell: navigationShell),
        ),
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
                routes: [
                  GoRoute(
                    path: ':${AppRoutes.grupoIdParam}',
                    name: AppRoutes.grupoDetalhe,
                    // Um provider por grupo aberto, criado com o id da rota e
                    // descartado ao voltar.
                    builder: (context, state) {
                      // Id inválido na URL vira um id que a API não acha: cai
                      // no 404 e a tela mostra o erro, sem caminho especial.
                      final id =
                          int.tryParse(
                            state.pathParameters[AppRoutes.grupoIdParam] ?? '',
                          ) ??
                          -1;
                      return MultiProvider(
                        providers: [
                          ChangeNotifierProvider(
                            create: (context) =>
                                GrupoDetalheProvider(
                                  context.read<GrupoService>(),
                                  id,
                                )..carregar(),
                          ),
                          ChangeNotifierProvider(
                            create: (context) =>
                                DespesasProvider(
                                  context.read<DespesaService>(),
                                  id,
                                )..carregar(),
                          ),
                          ChangeNotifierProvider(
                            create: (context) =>
                                ResumoProvider(
                                  context.read<GrupoService>(),
                                  id,
                                )..carregar(),
                          ),
                          ChangeNotifierProvider(
                            create: (context) =>
                                PagamentosProvider(
                                  context.read<PagamentoService>(),
                                  id,
                                )..carregar(),
                          ),
                        ],
                        child: const GrupoDetalheScreen(),
                      );
                    },
                  ),
                ],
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
