import 'package:dio/dio.dart';

import 'package:allypay_app/core/network/api_call.dart';
import 'package:allypay_app/model/grupo/divida.dart';
import 'package:allypay_app/model/grupo/grupo.dart';
import 'package:allypay_app/model/grupo/resumo_grupo.dart';
import 'package:allypay_app/model/pagina.dart';

class GrupoService {
  const GrupoService(this._dio);

  final Dio _dio;

  Future<Pagina<Grupo>> listar({int page = 0, int size = 20}) {
    return chamarApi(() async {
      final resposta = await _dio.get<Map<String, dynamic>>(
        '/grupos',
        queryParameters: {'page': page, 'size': size},
      );
      return Pagina<Grupo>.fromJson(resposta.data!, Grupo.fromJson);
    });
  }

  Future<Grupo> buscar(int grupoId) {
    return chamarApi(() async {
      final resposta = await _dio.get<Map<String, dynamic>>('/grupos/$grupoId');
      return Grupo.fromJson(resposta.data!);
    });
  }

  Future<Grupo> criar(String nomeGrupo) {
    return chamarApi(() async {
      final resposta = await _dio.post<Map<String, dynamic>>(
        '/grupos',
        data: {'nomeGrupo': nomeGrupo},
      );
      return Grupo.fromJson(resposta.data!);
    });
  }

  // só o dono; 403 para os demais.
  Future<Grupo> renomear(int grupoId, String nomeGrupo) {
    return chamarApi(() async {
      final resposta = await _dio.put<Map<String, dynamic>>(
        '/grupos/$grupoId',
        data: {'nomeGrupo': nomeGrupo},
      );
      return Grupo.fromJson(resposta.data!);
    });
  }

  Future<void> excluir(int grupoId) {
    return chamarApi(() => _dio.delete<void>('/grupos/$grupoId'));
  }

  // 404 quando não existe usuário com esse e-mail; 400 se já participa.
  Future<Grupo> adicionarParticipante(int grupoId, String email) {
    return chamarApi(() async {
      final resposta = await _dio.post<Map<String, dynamic>>(
        '/grupos/$grupoId/participantes',
        data: {'email': email},
      );
      return Grupo.fromJson(resposta.data!);
    });
  }

  // Dono remove qualquer um; membro só a si mesmo (= sair do grupo).
  // 400 se o alvo tem despesas ou pagamentos no grupo.
  Future<Grupo> removerParticipante(int grupoId, int usuarioId) {
    return chamarApi(() async {
      final resposta = await _dio.delete<Map<String, dynamic>>(
        '/grupos/$grupoId/participantes/$usuarioId',
      );
      return Grupo.fromJson(resposta.data!);
    });
  }

  Future<ResumoGrupo> resumo(int grupoId) {
    return chamarApi(() async {
      final resposta = await _dio.get<Map<String, dynamic>>(
        '/grupos/$grupoId/resumo',
      );
      return ResumoGrupo.fromJson(resposta.data!);
    });
  }

  Future<List<Divida>> dividas(int grupoId) {
    return chamarApi(() async {
      final resposta = await _dio.get<List<dynamic>>(
        '/grupos/$grupoId/dividas',
      );
      return (resposta.data ?? const [])
          .map((e) => Divida.fromJson(e as Map<String, dynamic>))
          .toList();
    });
  }
}
