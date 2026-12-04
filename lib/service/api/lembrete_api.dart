import "package:dio/dio.dart";

import "package:allypay_app/core/network/api_call.dart";

class LembreteApi {
  const LembreteApi(this._dio);

  final Dio _dio;

  Future<void> enviarLembreteDeDivida(int grupoId, int devedorId) {
    return chamarApi(() async {
      await _dio.post<void>("/grupos/$grupoId/lembretes", data: {"devedorId": devedorId});
    });
  }
}
