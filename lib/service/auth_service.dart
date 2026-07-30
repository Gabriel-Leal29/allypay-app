import 'package:dio/dio.dart';

import 'package:allypay_app/core/network/api_call.dart';
import 'package:allypay_app/core/network/api_exception.dart';
import 'package:allypay_app/model/auth/auth_session.dart';
import 'package:allypay_app/model/auth/usuario.dart';

/// Acesso aos endpoints de autenticação (`/auth/**`) e ao `/me`.
///
/// Traduz falhas do Dio em [ApiException] para a camada de estado/UI
class AuthService {
  const AuthService(this._dio);

  final Dio _dio;

  /// `POST /auth/login {email, senha}` → sessão. 401 = credenciais inválidas.
  Future<AuthSession> login(String email, String senha) {
    return chamarApi(() async {
      try {
        final resposta = await _dio.post<Map<String, dynamic>>(
          '/auth/login',
          data: {'email': email, 'senha': senha},
        );
        return AuthSession.fromJson(resposta.data!);
      } on DioException catch (e) {
        if (e.response?.statusCode != 401) rethrow;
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

  /// `POST /auth/register {nome, email, senha}` → 201 sem corpo.
  /// 400 = e-mail em uso ou dados inválidos (a `message` da API já é amigável).
  Future<void> register({
    required String nome,
    required String email,
    required String senha,
  }) {
    return chamarApi(
      () => _dio.post<void>(
        '/auth/register',
        data: {'nome': nome, 'email': email, 'senha': senha},
      ),
    );
  }

  /// `POST /auth/refresh {refreshToken}` → sessão nova (rotação).
  Future<AuthSession> refresh(String refreshToken) {
    return chamarApi(() async {
      final resposta = await _dio.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: {'refreshToken': refreshToken},
      );
      return AuthSession.fromJson(resposta.data!);
    });
  }

  /// `POST /auth/logout {refreshToken}` → 204 (idempotente).
  Future<void> logout(String refreshToken) {
    return chamarApi(
      () => _dio.post<void>('/auth/logout', data: {'refreshToken': refreshToken}),
    );
  }

  /// `GET /me` → dados do usuário logado.
  Future<Usuario> me() {
    return chamarApi(() async {
      final resposta = await _dio.get<Map<String, dynamic>>('/me');
      return Usuario.fromJson(resposta.data!);
    });
  }
}
