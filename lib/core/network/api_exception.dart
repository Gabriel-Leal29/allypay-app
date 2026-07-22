import 'package:dio/dio.dart';

/// Erro da API já traduzido para a UI.
///
/// A API devolve um corpo padrão `ApiErrorResponse`
/// `{timestamp, status, error, message, path}`, onde `message` já é amigável em
/// pt-BR — usamos ele direto quando existe.
///
/// Regra de ouro dos status:
/// - **401** = não autenticado (token ausente/expirado) → o interceptor tenta o
///   refresh; se falhar, volta pro login.
/// - **403** = autenticado mas sem permissão → mostrar a mensagem, **não** deslogar.
class ApiException implements Exception {
  const ApiException({required this.statusCode, required this.message});

  final int? statusCode;
  final String message;

  bool get naoAutenticado => statusCode == 401;
  bool get semPermissao => statusCode == 403;

  /// Nem chegou a haver resposta do servidor (sem internet, timeout, API fora).
  ///
  /// Distinção importante: aqui **não sabemos nada** sobre a validade da sessão,
  /// então nunca se deve apagar os tokens por causa disso.
  bool get falhaDeRede => statusCode == null;

  /// Constrói a partir de um erro do Dio, preferindo a `message` do corpo da API
  /// e caindo em mensagens genéricas amigáveis para falhas de rede.
  factory ApiException.fromDio(DioException erro) {
    final resposta = erro.response;
    final data = resposta?.data;

    String? mensagem;
    if (data is Map && data['message'] is String) {
      mensagem = data['message'] as String;
    }

    mensagem ??= switch (erro.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout =>
        'Tempo de conexão esgotado. Tente novamente.',
      DioExceptionType.connectionError =>
        'Não foi possível falar com o servidor. Verifique sua conexão.',
      _ => 'Algo deu errado. Tente novamente.',
    };

    return ApiException(statusCode: resposta?.statusCode, message: mensagem);
  }

  @override
  String toString() => 'ApiException($statusCode): $message';
}
