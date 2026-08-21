import 'package:dio/dio.dart';

import 'package:allypay_app/core/network/api_exception.dart';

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
