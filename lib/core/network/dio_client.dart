import 'package:dio/dio.dart';

import 'package:allypay_app/core/config/api_config.dart';

abstract final class DioClient {
  static Dio create(
    Interceptor authInterceptor, [
    Interceptor? conexaoInterceptor,
  ]) {
    final dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: ApiConfig.connectTimeout,
        receiveTimeout: ApiConfig.receiveTimeout,
        contentType: Headers.jsonContentType,
        // Só 2xx é sucesso; o resto vira DioException q tratarmos por status.
        validateStatus: (status) => status != null && status >= 200 && status < 300,
      ),
    );
    dio.interceptors.add(authInterceptor);
    // Depois do de auth: assim ele só vê o desfecho final, já com o retry do
    // refresh resolvido.
    if (conexaoInterceptor != null) dio.interceptors.add(conexaoInterceptor);
    return dio;
  }
}
