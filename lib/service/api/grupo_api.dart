import 'package:dio/dio.dart';

import 'package:allypay_app/core/network/api_call.dart';
import 'package:allypay_app/model/grupo/grupo.dart';
import 'package:allypay_app/model/pagina.dart';

class GrupoApi {
  const GrupoApi(this._dio);

  final Dio _dio;

  Future<Pagina<Grupo>> baixarPaginaDeGrupos({int page = 0, int size = 20}) {
    return chamarApi(() async {
      final resposta = await _dio.get<Map<String, dynamic>>(
        '/grupos',
        queryParameters: {'page': page, 'size': size},
      );
      return Pagina<Grupo>.fromJson(resposta.data!, Grupo.fromJson);
    });
  }

  Future<Grupo> baixarGrupoPorId(int grupoId) {
    return chamarApi(() async {
      final resposta = await _dio.get<Map<String, dynamic>>('/grupos/$grupoId');
      return Grupo.fromJson(resposta.data!);
    });
  }

  Future<Grupo> enviarCriacaoDeGrupo(
    String nomeGrupo, {
    String? chaveIdempotencia,
  }) {
    return chamarApi(() async {
      final resposta = await _dio.post<Map<String, dynamic>>(
        '/grupos',
        data: {'nomeGrupo': nomeGrupo},
        options: chaveIdempotencia == null
            ? null
            : Options(headers: {'Idempotency-Key': chaveIdempotencia}),
      );
      return Grupo.fromJson(resposta.data!);
    });
  }

  /// Só o dono renomeia; 403 para os demais.
  Future<Grupo> enviarEdicaoDeGrupo(int grupoId, String nomeGrupo) {
    return chamarApi(() async {
      final resposta = await _dio.put<Map<String, dynamic>>(
        '/grupos/$grupoId',
        data: {'nomeGrupo': nomeGrupo},
      );
      return Grupo.fromJson(resposta.data!);
    });
  }

  Future<void> enviarExclusaoDeGrupo(int grupoId) {
    return chamarApi(() => _dio.delete<void>('/grupos/$grupoId'));
  }

  /// 404 quando não existe usuário com esse e-mail; 400 se já participa.
  Future<Grupo> enviarAdicaoDeParticipante(int grupoId, String email) {
    return chamarApi(() async {
      final resposta = await _dio.post<Map<String, dynamic>>(
        '/grupos/$grupoId/participantes',
        data: {'email': email},
      );
      return Grupo.fromJson(resposta.data!);
    });
  }

  /// Dono remove qualquer um; membro só a si mesmo (= sair do grupo).
  /// 400 se o alvo tem despesas ou pagamentos no grupo.
  Future<Grupo> enviarRemocaoDeParticipante(int grupoId, int usuarioId) {
    return chamarApi(() async {
      final resposta = await _dio.delete<Map<String, dynamic>>(
        '/grupos/$grupoId/participantes/$usuarioId',
      );
      return Grupo.fromJson(resposta.data!);
    });
  }
}
