import 'package:dio/dio.dart';

import 'package:allypay_app/core/network/api_call.dart';
import 'package:allypay_app/model/auth/usuario.dart';

class UsuarioApi {
  const UsuarioApi(this._dio);

  final Dio _dio;

  Future<Usuario> enviarEdicaoDePerfil(String nome) {
    return chamarApi(() async {
      final resposta = await _dio.put<Map<String, dynamic>>(
        '/me',
        data: {'nome': nome},
      );
      return Usuario.fromJson(resposta.data!);
    });
  }

  /// `PUT /me/senha` → 204. O back **revoga todas as sessões** ao trocar, então
  /// depois disso o refresh token deste aparelho não vale mais. Senha atual
  /// errada vem como 400 (não 401), para não disparar o refresh do interceptor.
  Future<void> enviarTrocaDeSenha({
    required String senhaAtual,
    required String senhaNova,
  }) {
    return chamarApi(
      () => _dio.put<void>(
        '/me/senha',
        data: {'senhaAtual': senhaAtual, 'senhaNova': senhaNova},
      ),
    );
  }
}
