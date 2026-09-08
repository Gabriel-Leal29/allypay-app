import 'package:dio/dio.dart';

import 'package:allypay_app/core/network/api_call.dart';
import 'package:allypay_app/core/utils/formatters.dart';
import 'package:allypay_app/model/pagamento/pagamento.dart';
import 'package:allypay_app/model/pagina.dart';

class PagamentoApi {
  const PagamentoApi(this._dio);

  final Dio _dio;

  Future<Pagina<Pagamento>> baixarPaginaDePagamentos(int grupoId, {int page = 0, int size = 20}) {
    return chamarApi(() async {
      final resposta = await _dio.get<Map<String, dynamic>>(
        '/grupos/$grupoId/pagamentos',
        queryParameters: {'page': page, 'size': size},
      );
      return Pagina<Pagamento>.fromJson(resposta.data!, Pagamento.fromJson);
    });
  }

  Future<Pagamento> enviarCriacaoDePagamento(
    int grupoId, {
    required int recebedorId,
    required double valor,
    DateTime? data,
    String? chaveIdempotencia,
  }) {
    return chamarApi(() async {
      final resposta = await _dio.post<Map<String, dynamic>>(
        '/grupos/$grupoId/pagamentos',
        data: {'recebedorId': recebedorId, 'valor': valor, if (data != null) 'data': Formatters.dataParaApi(data)},
        options: chaveIdempotencia == null ? null : Options(headers: {'Idempotency-Key': chaveIdempotencia}),
      );
      return Pagamento.fromJson(resposta.data!);
    });
  }

  Future<void> enviarExclusaoDePagamento(int grupoId, int pagamentoId) {
    return chamarApi(() => _dio.delete<void>('/grupos/$grupoId/pagamentos/$pagamentoId'));
  }

  Future<Pagamento> enviarConfirmacaoDePagamento(int grupoId, int pagamentoId) {
    return _enviarDecisao(grupoId, pagamentoId, 'confirmar');
  }

  Future<Pagamento> enviarRejeicaoDePagamento(int grupoId, int pagamentoId) {
    return _enviarDecisao(grupoId, pagamentoId, 'rejeitar');
  }

  Future<Pagamento> _enviarDecisao(int grupoId, int pagamentoId, String acao) {
    return chamarApi(() async {
      final resposta = await _dio.post<Map<String, dynamic>>('/grupos/$grupoId/pagamentos/$pagamentoId/$acao');
      return Pagamento.fromJson(resposta.data!);
    });
  }
}
