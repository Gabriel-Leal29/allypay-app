import 'package:dio/dio.dart';

import 'package:allypay_app/core/network/api_call.dart';
import 'package:allypay_app/core/utils/formatters.dart';
import 'package:allypay_app/model/despesa/categoria.dart';
import 'package:allypay_app/model/despesa/despesa.dart';
import 'package:allypay_app/model/pagina.dart';

class DespesaApi {
  const DespesaApi(this._dio);

  final Dio _dio;

  Future<Pagina<Despesa>> baixarPaginaDeDespesas(
    int grupoId, {
    int page = 0,
    int size = 20,
  }) {
    return chamarApi(() async {
      final resposta = await _dio.get<Map<String, dynamic>>(
        '/grupos/$grupoId/despesas',
        queryParameters: {'page': page, 'size': size},
      );
      return Pagina<Despesa>.fromJson(resposta.data!, Despesa.fromJson);
    });
  }

  Future<Despesa> enviarCriacaoDeDespesa(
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

  Future<Despesa> enviarEdicaoDeDespesa(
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

  Future<void> enviarExclusaoDeDespesa(int grupoId, int despesaId) {
    return chamarApi(
      () => _dio.delete<void>('/grupos/$grupoId/despesas/$despesaId'),
    );
  }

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
