import 'package:dio/dio.dart';

import 'package:allypay_app/core/network/api_call.dart';
import 'package:allypay_app/model/grupo/grupo.dart';
import 'package:allypay_app/model/pagina.dart';

class GrupoService {
  const GrupoService(this._dio);

  final Dio _dio;

  /// `GET /grupos` — o back já ordena por nome, não precisamos mandar `sort`.
  Future<Pagina<Grupo>> listar({int page = 0, int size = 20}) {
    return chamarApi(() async {
      final resposta = await _dio.get<Map<String, dynamic>>(
        '/grupos',
        queryParameters: {'page': page, 'size': size},
      );
      return Pagina<Grupo>.fromJson(resposta.data!, Grupo.fromJson);
    });
  }

  /// `GET /grupos/{id}` — 403 se o usuário não participa do grupo.
  Future<Grupo> buscar(int grupoId) {
    return chamarApi(() async {
      final resposta = await _dio.get<Map<String, dynamic>>('/grupos/$grupoId');
      return Grupo.fromJson(resposta.data!);
    });
  }

  /// `POST /grupos` → 201 **com o grupo criado** (quem cria já entra como
  /// participante), então não precisa recarregar a lista para ter o id.
  Future<Grupo> criar(String nomeGrupo) {
    return chamarApi(() async {
      final resposta = await _dio.post<Map<String, dynamic>>(
        '/grupos',
        data: {'nomeGrupo': nomeGrupo},
      );
      return Grupo.fromJson(resposta.data!);
    });
  }

  /// `PUT /grupos/{id}` — só o dono; 403 para os demais.
  Future<Grupo> renomear(int grupoId, String nomeGrupo) {
    return chamarApi(() async {
      final resposta = await _dio.put<Map<String, dynamic>>(
        '/grupos/$grupoId',
        data: {'nomeGrupo': nomeGrupo},
      );
      return Grupo.fromJson(resposta.data!);
    });
  }

  /// `DELETE /grupos/{id}` → 204. Leva junto despesas e quitações do grupo.
  Future<void> excluir(int grupoId) {
    return chamarApi(() => _dio.delete<void>('/grupos/$grupoId'));
  }

  /// 404 quando não existe usuário com esse e-mail; 400 se já participa.
  Future<Grupo> adicionarParticipante(int grupoId, String email) {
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
  Future<Grupo> removerParticipante(int grupoId, int usuarioId) {
    return chamarApi(() async {
      final resposta = await _dio.delete<Map<String, dynamic>>(
        '/grupos/$grupoId/participantes/$usuarioId',
      );
      return Grupo.fromJson(resposta.data!);
    });
  }
}
