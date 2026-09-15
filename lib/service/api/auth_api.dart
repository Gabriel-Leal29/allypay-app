import 'package:dio/dio.dart';

import 'package:allypay_app/core/network/api_call.dart';
import 'package:allypay_app/core/network/api_exception.dart';
import 'package:allypay_app/model/auth/auth_session.dart';

class AuthApi {
  const AuthApi(this._dio);

  final Dio _dio;

  Future<AuthSession> enviarLogin(String email, String senha) {
    return chamarApi(() async {
      try {
        final resposta = await _dio.post<Map<String, dynamic>>('/auth/login', data: {'email': email, 'senha': senha});
        return AuthSession.fromJson(resposta.data!);
      } on DioException catch (e) {
        if (e.response?.statusCode != 401) {
          rethrow;
        }
        // O 401 do login é genérico de propósito; damos uma mensagem clara.
        throw ApiException(
          tipo: TipoFalha.naoAutenticado,
          message: 'E-mail ou senha incorretos.',
          statusCode: 401,
          causa: e,
        );
      }
    });
  }

  Future<void> enviarCadastro({required String nome, required String email, required String senha}) {
    return chamarApi(() => _dio.post<void>('/auth/register', data: {'nome': nome, 'email': email, 'senha': senha}));
  }

  Future<AuthSession> enviarRefresh(String refreshToken) {
    return chamarApi(() async {
      final resposta = await _dio.post<Map<String, dynamic>>('/auth/refresh', data: {'refreshToken': refreshToken});
      return AuthSession.fromJson(resposta.data!);
    });
  }

  Future<void> enviarLogout(String refreshToken) {
    return chamarApi(() => _dio.post<void>('/auth/logout', data: {'refreshToken': refreshToken}));
  }

  Future<void> enviarSolicitacaoDeCodigo(String email) {
    return chamarApi(() => _dio.post<void>('/auth/esqueci-senha', data: {'email': email}));
  }

  Future<void> enviarRedefinicaoDeSenha({required String email, required String codigo, required String senhaNova}) {
    return chamarApi(
      () => _dio.post<void>('/auth/redefinir-senha', data: {'email': email, 'codigo': codigo, 'senhaNova': senhaNova}),
    );
  }
}
