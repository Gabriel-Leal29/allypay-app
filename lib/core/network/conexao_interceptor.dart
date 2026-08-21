import 'package:dio/dio.dart';

class ConexaoInterceptor extends Interceptor {
  void Function(bool apiRespondeu)? aoMudar;

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    aoMudar?.call(true);
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    // Resposta com status (400, 403, 500…) prova que o servidor respondeu:
    // isso é erro de conteúdo, não de conexão.
    aoMudar?.call(err.response != null);
    handler.next(err);
  }
}
