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
}
