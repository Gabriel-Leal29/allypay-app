import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/network/auth_interceptor.dart';
import '../core/network/dio_client.dart';
import '../core/storage/auth_storage.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/auth/presentation/auth_provider.dart';
import 'router.dart';
import 'theme/app_theme.dart';

class AllyPayApp extends StatefulWidget {
  const AllyPayApp({super.key});

  @override
  State<AllyPayApp> createState() => _AllyPayAppState();
}

class _AllyPayAppState extends State<AllyPayApp> {
  late final AuthProvider _auth;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();

    // Grafo de dependências da auth, montado uma vez.
    final storage = AuthStorage();
    final interceptor = AuthInterceptor(storage: storage);
    final dio = DioClient.create(interceptor);
    final repository = AuthRepository(dio);

    _auth = AuthProvider(repository: repository, storage: storage);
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
    return ChangeNotifierProvider.value(
      value: _auth,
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
