import 'package:dio/dio.dart';

import 'package:allypay_app/core/network/api_call.dart';
import 'package:allypay_app/model/auth/usuario.dart';

class UsuarioApi {
  const UsuarioApi(this._dio);

  final Dio _dio;

  Future<Usuario> enviarEdicaoDePerfil(String nome) {
    return chamarApi(() async {
      final resposta = await _dio.put<Map<String, dynamic>>('/me', data: {'nome': nome});
      return Usuario.fromJson(resposta.data!);
    });
  }

  /// 200 com o perfil já com a `fotoUrl` nova
  Future<Usuario> enviarFoto(String caminho) {
    return chamarApi(() async {
      final form = FormData.fromMap({'foto': await MultipartFile.fromFile(caminho)});
      final resposta = await _dio.post<Map<String, dynamic>>('/me/foto', data: form);
      return Usuario.fromJson(resposta.data!);
    });
  }

  /// `DELETE /me/foto` → 204. Idempotente: remover sem ter foto também passa.
  Future<void> enviarExclusaoDaFoto() {
    return chamarApi(() => _dio.delete<void>('/me/foto'));
  }

  /// `PUT /me/senha` → 204. O back **revoga todas as sessões** ao trocar, então
  /// depois disso o refresh token deste aparelho não vale mais. Senha atual
  /// errada vem como 400 (não 401), para não disparar o refresh do interceptor.
  Future<void> enviarTrocaDeSenha({required String senhaAtual, required String senhaNova}) {
    return chamarApi(() => _dio.put<void>('/me/senha', data: {'senhaAtual': senhaAtual, 'senhaNova': senhaNova}));
  }

  /// Senha errada vem como 400, e o servidor já revoga as sessões e os tokens de push.
  Future<void> enviarExclusaoDaConta(String senha) {
    return chamarApi(() => _dio.delete<void>('/me', data: {'senha': senha}));
  }
}
