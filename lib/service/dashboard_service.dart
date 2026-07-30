import 'package:dio/dio.dart';

import 'package:allypay_app/core/network/api_call.dart';
import 'package:allypay_app/model/dashboard/dashboard_resumo.dart';

class DashboardService {
  const DashboardService(this._dio);

  final Dio _dio;

  Future<DashboardResumo> carregar() {
    return chamarApi(() async {
      final resposta = await _dio.get<Map<String, dynamic>>('/dashboard');
      return DashboardResumo.fromJson(resposta.data!);
    });
  }
}
