import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:allypay_app/core/network/auth_interceptor.dart';
import 'package:allypay_app/core/network/dio_client.dart';
import 'package:allypay_app/core/storage/auth_storage.dart';
import 'package:allypay_app/providers/auth_provider.dart';
import 'package:allypay_app/service/auth_service.dart';
import 'package:allypay_app/service/dashboard_service.dart';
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
  late final AuthProvider _auth;
  late final DashboardService _dashboardService;
  late final GrupoService _grupoService;
  late final DespesaService _despesaService;
  late final PagamentoService _pagamentoService;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();

    // Grafo de dependências da auth, montado uma vez.
    final storage = AuthStorage();
    final interceptor = AuthInterceptor(storage: storage);
    final dio = DioClient.create(interceptor);
    final authService = AuthService(dio);

    _auth = AuthProvider(service: authService, storage: storage);
    _dashboardService = DashboardService(dio);
    _grupoService = GrupoService(dio);
    _despesaService = DespesaService(dio);
    _pagamentoService = PagamentoService(dio);
    // Refresh que falha no meio de uma sessão → derruba pro login.
    interceptor.onSessionExpired = _auth.handleSessionExpired;

    _router = createRouter(_auth);

    // Religa a sessão salva (ou decide pelo login) logo no start.
    _auth.bootstrap();
  }

  @override
  void dispose() {
    _auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _auth),
        Provider.value(value: _dashboardService),
        Provider.value(value: _grupoService),
        Provider.value(value: _despesaService),
        Provider.value(value: _pagamentoService),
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
