import 'package:dio/dio.dart';

import 'package:allypay_app/core/config/api_config.dart';

/// Monta a instância do Dio usada por todo o app: base URL, timeouts e o
/// interceptor de autenticação (Bearer + refresh automático no 401).
abstract final class DioClient {
  static Dio create(Interceptor authInterceptor) {
    final dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: ApiConfig.connectTimeout,
        receiveTimeout: ApiConfig.receiveTimeout,
        contentType: Headers.jsonContentType,
        // Só 2xx é sucesso; o resto vira DioException para tratarmos por status.
        validateStatus: (status) => status != null && status >= 200 && status < 300,
      ),
    );
    dio.interceptors.add(authInterceptor);
    return dio;
  }
}
