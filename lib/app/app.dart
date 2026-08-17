import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:allypay_app/core/network/auth_interceptor.dart';
import 'package:allypay_app/core/network/conexao_interceptor.dart';
import 'package:allypay_app/core/network/dio_client.dart';
import 'package:allypay_app/core/storage/auth_storage.dart';
import 'package:allypay_app/database/app_database.dart';
import 'package:allypay_app/database/repository/dashboard_repository.dart';
import 'package:allypay_app/database/repository/despesa_repository.dart';
import 'package:allypay_app/database/repository/grupo_repository.dart';
import 'package:allypay_app/database/repository/pagamento_repository.dart';
import 'package:allypay_app/database/repository/resumo_repository.dart';
import 'package:allypay_app/database/repository/sincronizacao_repository.dart';
import 'package:allypay_app/providers/auth_provider.dart';
import 'package:allypay_app/providers/conexao_provider.dart';
import 'package:allypay_app/service/auth_service.dart';
import 'package:allypay_app/service/despesa_service.dart';
import 'package:allypay_app/service/grupo_service.dart';
import 'package:allypay_app/service/pagamento_service.dart';
import 'package:allypay_app/app/router.dart';
import 'package:allypay_app/app/theme/app_theme.dart';

class AllyPayApp extends StatefulWidget {
  const AllyPayApp({super.key});

  @override
  State<AllyPayApp> createState() => _AllyPayAppState();
}

class _AllyPayAppState extends State<AllyPayApp> {
  late final AppDatabase _db;
  late final AuthProvider _auth;
  late final GrupoService _grupoService;
  late final GrupoRepository _grupoRepository;
  late final DespesaRepository _despesaRepository;
  late final PagamentoRepository _pagamentoRepository;
  late final ResumoRepository _resumoRepository;
  late final DashboardRepository _dashboardRepository;
  late final DespesaService _despesaService;
  late final PagamentoService _pagamentoService;
  late final ConexaoProvider _conexao;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();

    // Banco local do modo offline. Abre de verdade só na primeira consulta.
    _db = AppDatabase();

    // Grafo de dependências da auth, montado uma vez.
    final storage = AuthStorage();
    final interceptor = AuthInterceptor(storage: storage);
    final conexaoInterceptor = ConexaoInterceptor();
    final dio = DioClient.create(interceptor, conexaoInterceptor); // entrega o interceptor ao Dio
    final authService = AuthService(dio);

    _auth = AuthProvider(service: authService, storage: storage);
    _grupoService = GrupoService(dio);
    _grupoRepository = GrupoRepository(_grupoService, _db);
    _despesaService = DespesaService(dio);
    _pagamentoService = PagamentoService(dio);
    _despesaRepository = DespesaRepository(_despesaService, _db);
    _pagamentoRepository = PagamentoRepository(_pagamentoService, _db);
    _dashboardRepository = DashboardRepository(
      _grupoRepository,
      _despesaRepository,
      _pagamentoRepository,
    );
    _resumoRepository = ResumoRepository(
      _grupoRepository,
      _despesaRepository,
      _pagamentoRepository,
    );
    _conexao = ConexaoProvider(SincronizacaoRepository(_db));
    // Toda requisição que termina diz se o servidor respondeu.
    conexaoInterceptor.aoMudar = (alcancavel) =>
        _conexao.registrar(alcancavel: alcancavel);

    // Refresh que falha no meio de uma sessão → derruba pro login.
    interceptor.onSessionExpired = _auth.handleSessionExpired;

    _router = createRouter(_auth);

    // Religa a sessão salva (ou decide pelo login) logo no start.
    _auth.bootstrap();
  }

  @override
  void dispose() {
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
        Provider.value(value: _grupoRepository),
        Provider.value(value: _despesaRepository),
        Provider.value(value: _pagamentoRepository),
        Provider.value(value: _resumoRepository),
        Provider.value(value: _dashboardRepository),
      ],
      child: MaterialApp.router(
        title: 'AllyPay',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.system,
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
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
