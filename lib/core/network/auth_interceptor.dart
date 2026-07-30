import 'package:dio/dio.dart';

import 'package:allypay_app/core/config/api_config.dart';
import 'package:allypay_app/core/storage/auth_storage.dart';

/// Como terminou uma tentativa de refresh.
///
/// A distinção entre [sessaoInvalida] e [falhaDeRede] é o que impede o app de
/// destruir uma sessão perfeitamente válida por causa de uma queda de sinal.
enum ResultadoRefresh {
  /// Par novo salvo, pode repetir a requisição.
  sucesso,

  /// O servidor recusou o refresh token (401/403): a sessão morreu de verdade.
  sessaoInvalida,

  /// Não deu para saber (sem internet, timeout, API fora, erro 5xx).
  falhaDeRede,
}

/// Interceptor de autenticação:
/// 1. anexa `Authorization: Bearer <token>` nas requisições protegidas;
/// 2. em resposta **401**, faz `POST /auth/refresh`, salva o par novo (rotação)
///    e **repete** a requisição original de forma transparente;
/// 3. se o servidor recusar o refresh, limpa o storage e avisa via
///    [onSessionExpired] para o app voltar ao login.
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

  /// Chamado só quando o servidor **recusa** o refresh — nunca por falha de rede.
  void Function()? onSessionExpired;

  /// Refresh em andamento — garante uma única chamada concorrente.
  Future<ResultadoRefresh>? _refreshEmAndamento;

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

    final resultado = await _garantirRefresh();

    // Servidor recusou: a sessão acabou mesmo, derruba pro login.
    if (resultado == ResultadoRefresh.sessaoInvalida) {
      onSessionExpired?.call();
      return handler.next(err);
    }

    // Sem rede ou servidor fora: preserva a sessão e deixa a tela mostrar o erro.
    if (resultado == ResultadoRefresh.falhaDeRede) {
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

  /// Dispara (ou aguarda) o refresh corrente.
  Future<ResultadoRefresh> _garantirRefresh() {
    return _refreshEmAndamento ??= _refresh().whenComplete(() {
      _refreshEmAndamento = null;
    });
  }

  Future<ResultadoRefresh> _refresh() async {
    final refreshToken = storage.refreshToken;
    if (refreshToken == null) return ResultadoRefresh.sessaoInvalida;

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
      return ResultadoRefresh.sucesso;
    } on DioException catch (e) {
      final status = e.response?.statusCode;

      // Só o servidor dizendo "não" mata a sessão. Sem resposta (rede) ou 5xx,
      // os tokens ficam — podem estar perfeitamente válidos.
      if (status == 401 || status == 403) {
        await storage.limparTokens();
        return ResultadoRefresh.sessaoInvalida;
      }
      return ResultadoRefresh.falhaDeRede;
    }
  }
}
