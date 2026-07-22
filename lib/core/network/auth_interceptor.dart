import 'package:dio/dio.dart';

import '../config/api_config.dart';
import '../storage/auth_storage.dart';

/// Interceptor de autenticação:
/// 1. anexa `Authorization: Bearer <token>` nas requisições protegidas;
/// 2. em resposta **401**, faz `POST /auth/refresh`, salva o par novo (rotação)
///    e **repete** a requisição original de forma transparente;
/// 3. se o refresh falhar, limpa o storage e avisa via [onSessionExpired] para
///    o app voltar ao login.
///
/// Detalhes que evitam laços e corridas:
/// - rotas `/auth/**` são ignoradas (login/refresh/logout são públicos) — assim
///   um 401 de credenciais erradas no login **não** dispara refresh;
/// - `_refreshDio` é um Dio "cru", sem este interceptor, usado tanto para o
///   refresh quanto para o retry — nunca reentra aqui;
/// - o refresh é *single-flight*: vários 401 simultâneos aguardam o mesmo
///   refresh em vez de disparar um para cada.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({required this.storage})
    : _refreshDio = Dio(
        BaseOptions(
          baseUrl: ApiConfig.baseUrl,
          connectTimeout: ApiConfig.connectTimeout,
          receiveTimeout: ApiConfig.receiveTimeout,
          contentType: Headers.jsonContentType,
        ),
      );

  final AuthStorage storage;
  final Dio _refreshDio;

  /// Chamado quando o refresh falha (sessão realmente expirada/revogada).
  void Function()? onSessionExpired;

  /// Refresh em andamento — garante uma única chamada concorrente.
  Future<bool>? _refreshEmAndamento;

  static const _extraJaTentado = 'auth_retry';

  bool _ehRotaAuth(String path) => path.contains('/auth/');

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (!_ehRotaAuth(options.path)) {
      final token = storage.accessToken;
      if (token != null) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final requisicao = err.requestOptions;
    final naoAutorizado = err.response?.statusCode == 401;
    final jaTentou = requisicao.extra[_extraJaTentado] == true;

    // Só tratamos 401 de rotas protegidas e que ainda não foram repetidas.
    if (!naoAutorizado || _ehRotaAuth(requisicao.path) || jaTentou) {
      return handler.next(err);
    }

    final renovou = await _garantirRefresh();
    if (!renovou) {
      onSessionExpired?.call();
      return handler.next(err);
    }

    // Repete a requisição original com o token novo, sem reentrar no interceptor.
    try {
      requisicao.extra[_extraJaTentado] = true;
      requisicao.headers['Authorization'] = 'Bearer ${storage.accessToken}';
      final resposta = await _refreshDio.fetch<dynamic>(requisicao);
      return handler.resolve(resposta);
    } on DioException catch (e) {
      return handler.reject(e);
    }
  }

  /// Dispara (ou aguarda) o refresh corrente. `true` = par novo salvo.
  Future<bool> _garantirRefresh() {
    return _refreshEmAndamento ??= _refresh().whenComplete(() {
      _refreshEmAndamento = null;
    });
  }

  Future<bool> _refresh() async {
    final refreshToken = storage.refreshToken;
    if (refreshToken == null) return false;

    try {
      final resposta = await _refreshDio.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: {'refreshToken': refreshToken},
      );
      final data = resposta.data!;
      await storage.atualizarTokens(
        access: data['token'] as String,
        refresh: data['refreshToken'] as String,
      );
      return true;
    } on DioException {
      await storage.limparTokens();
      return false;
    }
  }
}
