import "package:dio/dio.dart";

import "package:allypay_app/core/network/api_call.dart";

class DispositivoApi {
  const DispositivoApi(this._dio);

  final Dio _dio;

  Future<void> enviarRegistroDeDispositivo(String token, {required String plataforma}) {
    return chamarApi(() => _dio.post<void>("/me/dispositivos", data: {"token": token, "plataforma": plataforma}));
  }

  Future<void> enviarRemocaoDeDispositivo(String token) {
    return chamarApi(() => _dio.delete<void>("/me/dispositivos", data: {"token": token}));
  }
}
