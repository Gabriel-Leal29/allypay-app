import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import 'models/auth_session.dart';
import 'models/usuario.dart';

/// Acesso aos endpoints de autenticação (`/auth/**`) e ao `/me`.
///
/// Traduz falhas do Dio em [ApiException] para a camada de estado/UI
class AuthRepository {
  const AuthRepository(this._dio);

  final Dio _dio;

  /// `POST /auth/login {email, senha}` → sessão. 401 = credenciais inválidas.
  Future<AuthSession> login(String email, String senha) async {
    try {
      final resposta = await _dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: {'email': email, 'senha': senha},
      );
      return AuthSession.fromJson(resposta.data!);
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        // O 401 do login é genérico de propósito; damos uma mensagem clara.
        throw const ApiException(
          statusCode: 401,
          message: 'E-mail ou senha incorretos.',
        );
      }
      throw ApiException.fromDio(e);
    }
  }

  /// `POST /auth/register {nome, email, senha}` → 201 sem corpo.
  /// 400 = e-mail em uso ou dados inválidos (a `message` da API já é amigável).
  Future<void> register({
    required String nome,
    required String email,
    required String senha,
  }) async {
    try {
      await _dio.post<void>(
        '/auth/register',
        data: {'nome': nome, 'email': email, 'senha': senha},
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// `POST /auth/refresh {refreshToken}` → sessão nova (rotação).
  Future<AuthSession> refresh(String refreshToken) async {
    try {
      final resposta = await _dio.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: {'refreshToken': refreshToken},
      );
      return AuthSession.fromJson(resposta.data!);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// `POST /auth/logout {refreshToken}` → 204 (idempotente).
  Future<void> logout(String refreshToken) async {
    try {
      await _dio.post<void>('/auth/logout', data: {'refreshToken': refreshToken});
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  /// `GET /me` → dados do usuário logado.
  Future<Usuario> me() async {
    try {
      final resposta = await _dio.get<Map<String, dynamic>>('/me');
      return Usuario.fromJson(resposta.data!);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}
