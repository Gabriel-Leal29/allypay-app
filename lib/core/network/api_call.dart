import 'package:dio/dio.dart';

import 'package:allypay_app/core/network/api_exception.dart';

/// Fronteira da camada de dados: tudo que sai de um service é [ApiException].
///
/// Envolve a chamada **e** o parse — um JSON fora do contrato vira falha
/// tratável em vez de estourar cru na tela.
Future<T> chamarApi<T>(Future<T> Function() acao) async {
  try {
    return await acao();
  } on ApiException {
    rethrow;
  } on DioException catch (e) {
    throw ApiException.fromDio(e);
  } catch (e) {
    throw ApiException.inesperada(e);
  }
}
