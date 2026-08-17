import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:allypay_app/model/auth/usuario_resumo.dart';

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
import 'package:allypay_app/database/repository/dashboard_repository.dart';
import 'package:allypay_app/database/repository/despesa_repository.dart';
import 'package:allypay_app/database/repository/grupo_repository.dart';
import 'package:allypay_app/database/repository/pagamento_repository.dart';
import 'package:allypay_app/database/repository/resumo_repository.dart';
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
  /// continuar visível. O id da rota é o **local**: um grupo criado offline
  /// precisa poder ser aberto antes de existir no servidor.
  static const grupoDetalhe = 'grupo-detalhe';
  static const grupoIdParam = 'grupoId';
}

/// Quem está lançando: offline não há servidor para carimbar o "pago por".
/// Estas rotas só existem autenticadas, então o usuário está sempre lá.
UsuarioResumo _autorLogado(BuildContext context) {
  final usuario = context.read<AuthProvider>().usuario;
  return UsuarioResumo(id: usuario?.id ?? 0, nome: usuario?.nome ?? '');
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
                  DashboardProvider(
                    context.read<DashboardRepository>(),
                    // A casca só existe autenticada, então o usuário está lá.
                    context.read<AuthProvider>().usuario?.id ?? 0,
                  )..carregar(),
            ),
            ChangeNotifierProvider(
              create: (context) =>
                  GruposProvider(
                    context.read<GrupoRepository>(),
                    _autorLogado(context),
                  )..carregar(),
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
                      // Id inválido na URL vira um id que não existe no banco:
                      // a tela mostra o erro, sem caminho especial.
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
                                  context.read<GrupoRepository>(),
                                  id,
                                )..carregar(),
                          ),
                          ChangeNotifierProvider(
                            create: (context) =>
                                DespesasProvider(
                                  context.read<DespesaRepository>(),
                                  id,
                                  _autorLogado(context),
                                )..carregar(),
                          ),
                          ChangeNotifierProvider(
                            create: (context) =>
                                ResumoProvider(
                                  context.read<ResumoRepository>(),
                                  id,
                                )..carregar(),
                          ),
                          ChangeNotifierProvider(
                            create: (context) =>
                                PagamentosProvider(
                                  context.read<PagamentoRepository>(),
                                  id,
                                  _autorLogado(context),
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
