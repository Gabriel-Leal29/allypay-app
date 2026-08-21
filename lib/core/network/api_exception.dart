import 'package:dio/dio.dart';

/// O que deu errado — é por aqui que a UI e o cache offline decidem o que
/// fazer, sem depender do texto da mensagem.
enum TipoFalha {
  semConexao,
  tempoEsgotado,
  naoAutenticado,
  semPermissao,
  naoEncontrado,
  dadoInvalido,
  servidor,

  /// Status inesperado ou erro que não veio do Dio (falha de parse, bug).
  desconhecido,
}

/// Erro da API já traduzido para a UI.
///
/// A API devolve `{timestamp, status, error, message, path}`, com `message`
/// amigável em pt-BR — usamos ele direto quando existe.
///
/// Regra de ouro: **401** = não autenticado → o interceptor tenta o refresh e,
/// falhando, volta pro login. **403** = sem permissão → mostrar a mensagem e
/// **não** deslogar.
class ApiException implements Exception {
  const ApiException({
    required this.tipo,
    required this.message,
    this.statusCode,
    this.causa,
  });

  final TipoFalha tipo;

  /// Pronta para a tela — a da API quando existe.
  final String message;

  final int? statusCode;

  /// Erro original, só para depuração.
  final Object? causa;

  bool get naoAutenticado => tipo == TipoFalha.naoAutenticado;
  bool get semPermissao => tipo == TipoFalha.semPermissao;

  /// Não deu para saber o que o servidor pensa. Nunca apagar tokens nem
  /// descartar cache por causa disso — é o gancho do modo offline.
  bool get falhaDeRede =>
      tipo == TipoFalha.semConexao || tipo == TipoFalha.tempoEsgotado;

  factory ApiException.fromDio(DioException erro) {
    final resposta = erro.response;
    final status = resposta?.statusCode;

    // Sem resposta = problema de comunicação, qualquer que seja a causa.
    final tipo = status == null
        ? switch (erro.type) {
            DioExceptionType.connectionTimeout ||
            DioExceptionType.sendTimeout ||
            DioExceptionType.receiveTimeout => TipoFalha.tempoEsgotado,
            _ => TipoFalha.semConexao,
          }
        : switch (status) {
            400 => TipoFalha.dadoInvalido,
            401 => TipoFalha.naoAutenticado,
            403 => TipoFalha.semPermissao,
            404 => TipoFalha.naoEncontrado,
            >= 500 => TipoFalha.servidor,
            _ => TipoFalha.desconhecido,
          };

    final data = resposta?.data;
    final mensagemDaApi = (data is Map && data['message'] is String)
        ? data['message'] as String
        : null;

    return ApiException(
      tipo: tipo,
      message: mensagemDaApi ?? mensagemPadrao(tipo),
      statusCode: status,
      causa: erro,
    );
  }

  /// Erro que não veio do Dio (parse quebrado, bug): a camada de dados nunca
  /// deixa vazar um erro cru para a UI.
  factory ApiException.inesperada(Object erro) => ApiException(
    tipo: TipoFalha.desconhecido,
    message: mensagemPadrao(TipoFalha.desconhecido),
    causa: erro,
  );

  static String mensagemPadrao(TipoFalha tipo) => switch (tipo) {
    TipoFalha.semConexao =>
      'Não foi possível falar com o servidor. Verifique sua conexão.',
    TipoFalha.tempoEsgotado => 'O servidor demorou para responder. Tente novamente.',
    TipoFalha.naoAutenticado => 'Sua sessão expirou. Entre novamente.',
    TipoFalha.semPermissao => 'Você não tem permissão para fazer isso.',
    TipoFalha.naoEncontrado => 'Não encontramos o que você procura.',
    TipoFalha.dadoInvalido => 'Confira os dados e tente novamente.',
    TipoFalha.servidor => 'O servidor teve um problema. Tente de novo em instantes.',
    TipoFalha.desconhecido => 'Algo deu errado. Tente novamente.',
  };

  @override
  String toString() => 'ApiException(${tipo.name}, $statusCode): $message';
}
