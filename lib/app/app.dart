import "package:flutter/material.dart";
import "package:flutter_localizations/flutter_localizations.dart";
import "package:go_router/go_router.dart";
import "package:provider/provider.dart";

import "package:allypay_app/app/notificacoes_push.dart";
import "package:allypay_app/core/network/auth_interceptor.dart";
import "package:allypay_app/core/network/conexao_interceptor.dart";
import "package:allypay_app/core/network/dio_client.dart";
import "package:allypay_app/core/push/mensageria_push.dart";
import "package:allypay_app/core/storage/auth_storage.dart";
import "package:allypay_app/database/app_database.dart";
import "package:allypay_app/database/repository/despesa_repository.dart";
import "package:allypay_app/database/repository/grupo_repository.dart";
import "package:allypay_app/database/repository/lembrete_repository.dart";
import "package:allypay_app/database/repository/pagamento_repository.dart";
import "package:allypay_app/database/repository/sincronizacao_repository.dart";
import "package:allypay_app/providers/auth_provider.dart";
import "package:allypay_app/providers/conexao_provider.dart";
import "package:allypay_app/service/api/auth_api.dart";
import "package:allypay_app/service/api/convite_api.dart";
import "package:allypay_app/service/api/despesa_api.dart";
import "package:allypay_app/service/api/dispositivo_api.dart";
import "package:allypay_app/service/api/grupo_api.dart";
import "package:allypay_app/service/api/lembrete_api.dart";
import "package:allypay_app/service/api/pagamento_api.dart";
import "package:allypay_app/service/api/usuario_api.dart";
import "package:allypay_app/service/convite_service.dart";
import "package:allypay_app/service/dashboard_service.dart";
import "package:allypay_app/service/despesa_service.dart";
import "package:allypay_app/service/grupo_service.dart";
import "package:allypay_app/service/lembrete_service.dart";
import "package:allypay_app/service/notificacao_service.dart";
import "package:allypay_app/service/pagamento_service.dart";
import "package:allypay_app/service/perfil_service.dart";
import "package:allypay_app/service/resumo_service.dart";
import "package:allypay_app/app/router.dart";
import "package:allypay_app/app/theme/app_theme.dart";

class AllyPayApp extends StatefulWidget {
  const AllyPayApp({super.key, this.mensageria});

  /// Null desliga o push: teste, ou Firebase que não subiu.
  final MensageriaPush? mensageria;

  @override
  State<AllyPayApp> createState() => _AllyPayAppState();
}

class _AllyPayAppState extends State<AllyPayApp> {
  late final AppDatabase _db;
  late final AuthProvider _auth;
  late final ConexaoProvider _conexao;
  late final SincronizacaoRepository _sincronizacaoRepository;
  late final GrupoService _grupoService;
  late final DespesaService _despesaService;
  late final PagamentoService _pagamentoService;
  late final ResumoService _resumoService;
  late final LembreteService _lembreteService;
  late final ConviteService _conviteService;
  late final DashboardService _dashboardService;
  late final GoRouter _router;
  late final NotificacoesPush _push;

  final _messenger = GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();

    _db = AppDatabase();

    final storage = AuthStorage();
    final interceptor = AuthInterceptor(storage: storage);
    final conexaoInterceptor = ConexaoInterceptor();
    final dio = DioClient.create(interceptor, conexaoInterceptor);

    final gruposRepository = GrupoRepository(_db);
    final despesasRepository = DespesaRepository(_db);
    final pagamentosRepository = PagamentoRepository(_db);
    // Guardado num campo porque o badge de confirmações também precisa dele.
    _sincronizacaoRepository = SincronizacaoRepository(_db);

    _grupoService = GrupoService(GrupoApi(dio), gruposRepository);
    _despesaService = DespesaService(DespesaApi(dio), despesasRepository, gruposRepository);
    _pagamentoService = PagamentoService(PagamentoApi(dio), pagamentosRepository, gruposRepository);
    _resumoService = ResumoService(_grupoService, _despesaService, _pagamentoService);
    _conviteService = ConviteService(ConviteApi(dio), gruposRepository);
    _lembreteService = LembreteService(LembreteApi(dio), LembreteRepository(_db), gruposRepository);
    _dashboardService = DashboardService(_grupoService, _despesaService, _pagamentoService);

    final mensageria = widget.mensageria ?? const MensageriaDesligada();
    final notificacaoService = NotificacaoService(
      mensageria,
      DispositivoApi(dio),
      _grupoService,
      _despesaService,
      _pagamentoService,
    );

    _auth = AuthProvider(
      api: AuthApi(dio),
      perfilService: PerfilService(
        UsuarioApi(dio),
        gruposRepository,
        despesasRepository,
        pagamentosRepository,
        _sincronizacaoRepository,
      ),
      notificacaoService: notificacaoService,
      storage: storage,
    );
    _conexao = ConexaoProvider(_sincronizacaoRepository);
    // A fila de pendentes é de quem está logado: troca de conta troca a conta
    // observada, e o logout desliga.
    _auth.addListener(() => _conexao.observarPendentesDe(_auth.usuario?.id));

    conexaoInterceptor.aoMudar = (apiRespondeu) => _conexao.registrar(apiRespondeu: apiRespondeu);

    interceptor.onSessionExpired = _auth.handleSessionExpired;
    interceptor.onSessionRenewed = _auth.aoRenovarSessao;

    _router = createRouter(_auth);
    _push = NotificacoesPush(
      mensageria: mensageria,
      notificacaoService: notificacaoService,
      auth: _auth,
      router: _router,
      messenger: _messenger,
    );

    _auth.bootstrap();
    _push.iniciar();
  }

  @override
  void dispose() {
    _push.dispose();
    _auth.dispose();
    _conexao.dispose();
    _db.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider.value(value: _db),
        ChangeNotifierProvider.value(value: _auth),
        ChangeNotifierProvider.value(value: _conexao),
        Provider.value(value: _sincronizacaoRepository),
        Provider.value(value: _grupoService),
        Provider.value(value: _despesaService),
        Provider.value(value: _pagamentoService),
        Provider.value(value: _resumoService),
        Provider.value(value: _lembreteService),
        Provider.value(value: _conviteService),
        Provider.value(value: _dashboardService),
        Provider.value(value: _push),
      ],
      child: MaterialApp.router(
        title: "AllyPay",
        scaffoldMessengerKey: _messenger,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.system,
        locale: const Locale("pt", "BR"),
        supportedLocales: const [Locale("pt", "BR")],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        routerConfig: _router,
      ),
    );
  }
}
