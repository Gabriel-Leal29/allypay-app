import 'package:dio/dio.dart';

import 'package:allypay_app/core/network/api_call.dart';
import 'package:allypay_app/core/utils/formatters.dart';
import 'package:allypay_app/model/despesa/categoria.dart';
import 'package:allypay_app/model/despesa/despesa.dart';
import 'package:allypay_app/model/pagina.dart';

class DespesaService {
  const DespesaService(this._dio);

  final Dio _dio;

  /// `GET /grupos/{id}/despesas` — o back já ordena por data (mais recente
  /// primeiro), então não mandamos `sort`.
  Future<Pagina<Despesa>> listar(int grupoId, {int page = 0, int size = 20}) {
    return chamarApi(() async {
      final resposta = await _dio.get<Map<String, dynamic>>(
        '/grupos/$grupoId/despesas',
        queryParameters: {'page': page, 'size': size},
      );
      return Pagina<Despesa>.fromJson(resposta.data!, Despesa.fromJson);
    });
  }

  /// `POST` → 201 com a despesa criada. Quem paga é o usuário logado.
  /// A [chaveIdempotencia] vai no header `Idempotency-Key`: se a resposta se
  /// perder e a fila reenviar, o servidor devolve o mesmo registro em vez de
  /// criar uma segunda despesa.
  Future<Despesa> criar(
    int grupoId, {
    required String descricao,
    required double valor,
    DateTime? data,
    Categoria? categoria,
    String? chaveIdempotencia,
  }) {
    return chamarApi(() async {
      final resposta = await _dio.post<Map<String, dynamic>>(
        '/grupos/$grupoId/despesas',
        data: _corpo(
          descricao: descricao,
          valor: valor,
          data: data,
          categoria: categoria,
        ),
        options: chaveIdempotencia == null
            ? null
            : Options(headers: {'Idempotency-Key': chaveIdempotencia}),
      );
      return Despesa.fromJson(resposta.data!);
    });
  }

  /// `PUT` → 200 com a despesa atualizada. 403 para quem não pagou.
  Future<Despesa> editar(
    int grupoId,
    int despesaId, {
    required String descricao,
    required double valor,
    DateTime? data,
    Categoria? categoria,
  }) {
    return chamarApi(() async {
      final resposta = await _dio.put<Map<String, dynamic>>(
        '/grupos/$grupoId/despesas/$despesaId',
        data: _corpo(
          descricao: descricao,
          valor: valor,
          data: data,
          categoria: categoria,
        ),
      );
      return Despesa.fromJson(resposta.data!);
    });
  }

  /// `DELETE` → 204. Só quem pagou a despesa pode excluir.
  Future<void> excluir(int grupoId, int despesaId) {
    return chamarApi(
      () => _dio.delete<void>('/grupos/$grupoId/despesas/$despesaId'),
    );
  }

  /// Criar e editar mandam o mesmo corpo. Data e categoria ficam de fora
  /// quando nulas: o back usa hoje como data e aceita despesa sem categoria.
  Map<String, dynamic> _corpo({
    required String descricao,
    required double valor,
    DateTime? data,
    Categoria? categoria,
  }) {
    return {
      'descricao': descricao,
      'valor': valor,
      if (data != null) 'data': Formatters.dataParaApi(data),
      if (categoria != null) 'categoria': categoria.valorApi,
    };
  }
}
