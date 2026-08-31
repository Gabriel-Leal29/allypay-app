import 'package:dio/dio.dart';

import 'package:allypay_app/core/config/api_config.dart';
import 'package:allypay_app/core/storage/auth_storage.dart';
import 'package:allypay_app/model/auth/usuario.dart';

enum ResultadoRefresh {
  sucesso,

  /// O servidor recusou o refresh token (401/403).
  sessaoInvalida,

  /// Não deu para saber: sem internet, timeout, API fora, 5xx.
  falhaDeRede,
}

/// Anexa o `Bearer` e, em 401, faz `POST /auth/refresh` e repete a requisição.
///
/// Detalhes que evitam laços e corridas:
/// - rotas `/auth/**` são ignoradas, senão um 401 de senha errada no login
///   dispararia um refresh;
/// - `_refreshDio` não tem interceptors, então nem o refresh nem o retry
///   reentram aqui;
/// - o refresh é *single-flight*: vários 401 simultâneos aguardam o mesmo.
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

  /// Chamado a cada refresh bem-sucedido, com o usuário que veio na resposta.
  /// É o que mantém a `fotoUrl` (assinada, ~60 min) viva ao longo da sessão.
  void Function(Usuario usuario)? onSessionRenewed;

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

    if (!naoAutorizado || _ehRotaAuth(requisicao.path) || jaTentou) {
      return handler.next(err);
    }

    final resultado = await _garantirRefresh();

    if (resultado == ResultadoRefresh.sessaoInvalida) {
      onSessionExpired?.call();
      return handler.next(err);
    }

    // Preserva a sessão e deixa a tela mostrar o erro.
    if (resultado == ResultadoRefresh.falhaDeRede) {
      return handler.next(err);
    }

    try {
      requisicao.extra[_extraJaTentado] = true;
      requisicao.headers['Authorization'] = 'Bearer ${storage.accessToken}';
      final resposta = await _refreshDio.fetch<dynamic>(requisicao);
      return handler.resolve(resposta);
    } on DioException catch (e) {
      return handler.reject(e);
    }
  }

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

      // O `usuario` da resposta traz uma `fotoUrl` recém-assinada. Descartá-lo
      // deixaria a URL em memória expirar junto com o token antigo.
      final usuario = data['usuario'];
      if (usuario is Map<String, dynamic>) {
        onSessionRenewed?.call(Usuario.fromJson(usuario));
      }

      return ResultadoRefresh.sucesso;
    } on DioException catch (e) {
      final status = e.response?.statusCode;

      // Só o servidor dizendo "não" mata a sessão; sem resposta ou 5xx, os
      // tokens ficam — podem estar perfeitamente válidos.
      if (status == 401 || status == 403) {
        await storage.limparTokens();
        return ResultadoRefresh.sessaoInvalida;
      }
      return ResultadoRefresh.falhaDeRede;
    }
  }
}
