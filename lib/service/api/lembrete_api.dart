import "package:dio/dio.dart";

import "package:allypay_app/core/network/api_call.dart";

class LembreteApi {
  const LembreteApi(this._dio);

  final Dio _dio;

  /// Pede ao servidor um push de lembrete para quem deve. Quem escreve o texto
  /// e quem segura o limite de um por dia é ele.
  Future<void> enviarLembreteDeDivida(int grupoId, int devedorId) {
    return chamarApi(() async {
      await _dio.post<void>("/grupos/$grupoId/lembretes", data: {"devedorId": devedorId});
    });
  }
}
