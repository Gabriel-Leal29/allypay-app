import "package:flutter/widgets.dart";
import "package:go_router/go_router.dart";
import "package:provider/provider.dart";

import "package:allypay_app/model/auth/usuario_resumo.dart";

import "package:allypay_app/database/repository/sincronizacao_repository.dart";
import "package:allypay_app/providers/auth_provider.dart";
import "package:allypay_app/providers/confirmacoes_provider.dart";
import "package:allypay_app/providers/convites_provider.dart";
import "package:allypay_app/providers/dashboard_provider.dart";
import "package:allypay_app/providers/despesas_provider.dart";
import "package:allypay_app/providers/grupo_detalhe_provider.dart";
import "package:allypay_app/providers/grupos_provider.dart";
import "package:allypay_app/providers/pagamentos_provider.dart";
import "package:allypay_app/providers/resumo_provider.dart";
import "package:allypay_app/screens/auth/esqueci_senha_screen.dart";
import "package:allypay_app/screens/auth/login_screen.dart";
import "package:allypay_app/screens/auth/redefinir_senha_screen.dart";
import "package:allypay_app/screens/auth/register_screen.dart";
import "package:allypay_app/screens/auth/splash_screen.dart";
import "package:allypay_app/screens/convites/convites_screen.dart";
import "package:allypay_app/screens/dashboard/dashboard_screen.dart";
import "package:allypay_app/screens/grupos/grupo_detalhe_screen.dart";
import "package:allypay_app/screens/grupos/grupos_screen.dart";
import "package:allypay_app/screens/perfil/perfil_screen.dart";
import "package:allypay_app/service/convite_service.dart";
import "package:allypay_app/service/dashboard_service.dart";
import "package:allypay_app/service/despesa_service.dart";
import "package:allypay_app/service/grupo_service.dart";
import "package:allypay_app/service/lembrete_service.dart";
import "package:allypay_app/service/pagamento_service.dart";
import "package:allypay_app/service/resumo_service.dart";
import "package:allypay_app/widgets/scaffold_with_nav_bar.dart";

abstract final class AppRoutes {
  static const splash = "splash";
  static const splashPath = "/splash";
  static const login = "login";
  static const loginPath = "/login";
  static const registro = "registro";
  static const registroPath = "/registro";
  static const esqueciSenha = "esqueci-senha";
  static const esqueciSenhaPath = "/esqueci-senha";
  static const redefinirSenha = "redefinir-senha";
  static const redefinirSenhaPath = "/redefinir-senha";

  static const inicio = "inicio";
  static const grupos = "grupos";
  static const perfil = "perfil";

  /// Sub-rota da aba, para a bottom bar continuar visível. O id é o **local**:
  /// grupo criado offline precisa abrir antes de existir no servidor.
  static const grupoDetalhe = "grupo-detalhe";
  static const grupoIdParam = "grupoId";

  /// Convites recebidos. Mora debaixo de `/grupos` porque é de onde se entra
  /// num grupo — e precisa ser declarada **antes** do `:grupoId`, senão
  /// "convites" seria lido como id.
  static const convites = "convites";

  /// `?aba=` do detalhe, para o push abrir direto no que avisou.
  static const abaParam = "aba";
  static const abaDespesas = "despesas";
  static const abaAcertos = "acertos";
}

/// Telas que existem sem sessão. Deslogado, tudo fora daqui cai no login;
/// logado, estar em qualquer uma delas manda para o início.
const _rotasDeEntrada = {
  AppRoutes.loginPath,
  AppRoutes.registroPath,
  AppRoutes.esqueciSenhaPath,
  AppRoutes.redefinirSenhaPath,
};

/// Quem está lançando: offline não há servidor para carimbar o "pago por".
/// Estas rotas só existem autenticadas, então o fallback nunca é usado.
UsuarioResumo _autorLogado(BuildContext context) {
  final usuario = context.read<AuthProvider>().usuario;
  return UsuarioResumo(id: usuario?.id ?? 0, nome: usuario?.nome ?? "");
}

/// `refreshListenable` reavalia o redirect sempre que o status de auth muda.
GoRouter createRouter(AuthProvider auth) {
  return GoRouter(
    initialLocation: "/",
    refreshListenable: auth,
    redirect: (context, state) {
      final status = auth.status;
      final local = state.matchedLocation;
      final noSplash = local == AppRoutes.splashPath;
      final naEntrada = _rotasDeEntrada.contains(local);

      switch (status) {
        case AuthStatus.unknown:
          return noSplash ? null : AppRoutes.splashPath;
        case AuthStatus.unauthenticated:
          return naEntrada ? null : AppRoutes.loginPath;
        // Logado: tira das telas de entrada.
        case AuthStatus.authenticated:
          return (noSplash || naEntrada) ? "/" : null;
      }
    },
    routes: [
      GoRoute(path: AppRoutes.splashPath, name: AppRoutes.splash, builder: (context, state) => const SplashScreen()),
      GoRoute(path: AppRoutes.loginPath, name: AppRoutes.login, builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: AppRoutes.registroPath,
        name: AppRoutes.registro,
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.esqueciSenhaPath,
        name: AppRoutes.esqueciSenha,
        builder: (context, state) => EsqueciSenhaScreen(emailInicial: state.extra as String?),
      ),
      GoRoute(
        path: AppRoutes.redefinirSenhaPath,
        name: AppRoutes.redefinirSenha,
        builder: (context, state) {
          final email = state.extra;
          if (email is! String || email.isEmpty) {
            return const EsqueciSenhaScreen();
          }
          return RedefinirSenhaScreen(email: email);
        },
      ),
      StatefulShellRoute.indexedStack(
        // Os providers das abas vivem na casca, não em cada rota: assim uma aba
        // enxerga a outra (criar grupo precisa atualizar o dashboard) e todos
        // morrem juntos no logout, sem sobrar dado do usuário anterior.
        builder: (context, state, navigationShell) => MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (context) =>
                  DashboardProvider(context.read<DashboardService>(), context.read<AuthProvider>().usuario?.id ?? 0)
                    ..carregar(),
            ),
            ChangeNotifierProvider(
              create: (context) =>
                  GruposProvider(context.read<GrupoService>(), context.read<ResumoService>(), _autorLogado(context))
                    ..carregar(),
            ),
            // Badge de "acertos esperando você": stream do drift, se corrige
            // sozinho quando o usuário confirma ou o sync traz novidade.
            ChangeNotifierProvider(
              create: (context) => ConfirmacoesProvider(
                context.read<SincronizacaoRepository>(),
                context.read<AuthProvider>().usuario?.id ?? 0,
              ),
            ),
            // Convite não tem cache: é o servidor que diz se ainda existe.
            ChangeNotifierProvider(create: (context) => ConvitesProvider(context.read<ConviteService>())..carregar()),
          ],
          child: ScaffoldWithNavBar(navigationShell: navigationShell),
        ),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: "/", name: AppRoutes.inicio, builder: (context, state) => const DashboardScreen())],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: "/grupos",
                name: AppRoutes.grupos,
                builder: (context, state) => const GruposScreen(),
                routes: [
                  GoRoute(
                    path: AppRoutes.convites,
                    name: AppRoutes.convites,
                    builder: (context, state) => const ConvitesScreen(),
                  ),
                  GoRoute(
                    path: ":${AppRoutes.grupoIdParam}",
                    name: AppRoutes.grupoDetalhe,
                    // Um provider por grupo aberto, descartado ao voltar.
                    builder: (context, state) {
                      // Id inválido na URL vira id inexistente no banco: a tela
                      // mostra o erro, sem caminho especial.
                      final id = int.tryParse(state.pathParameters[AppRoutes.grupoIdParam] ?? "") ?? -1;
                      return MultiProvider(
                        providers: [
                          ChangeNotifierProvider(
                            create: (context) => GrupoDetalheProvider(context.read<GrupoService>(), id)..carregar(),
                          ),
                          ChangeNotifierProvider(
                            create: (context) =>
                                DespesasProvider(context.read<DespesaService>(), id, _autorLogado(context))..carregar(),
                          ),
                          ChangeNotifierProvider(
                            create: (context) =>
                                ResumoProvider(context.read<ResumoService>(), context.read<LembreteService>(), id)
                                  ..carregar(),
                          ),
                          ChangeNotifierProvider(
                            create: (context) =>
                                PagamentosProvider(context.read<PagamentoService>(), id, _autorLogado(context))
                                  ..carregar(),
                          ),
                        ],
                        child: GrupoDetalheScreen(aba: state.uri.queryParameters[AppRoutes.abaParam]),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: "/perfil", name: AppRoutes.perfil, builder: (context, state) => const PerfilScreen()),
            ],
          ),
        ],
      ),
    ],
  );
}
