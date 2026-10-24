import "package:dio/dio.dart";

import "package:allypay_app/core/network/api_call.dart";
import "package:allypay_app/model/convite/convite.dart";

class ConviteApi {
  const ConviteApi(this._dio);

  final Dio _dio;

  /// Convite não entra no grupo: ele nasce pendente e dispara push para quem
  /// foi convidado.
  Future<Convite> enviarConviteParaGrupo(int grupoId, String email) {
    return chamarApi(() async {
      final resposta = await _dio.post<Map<String, dynamic>>("/grupos/$grupoId/convites", data: {"email": email});
      return Convite.fromJson(resposta.data!);
    });
  }

  /// Os convites que **eu** recebi e ainda não respondi.
  Future<List<Convite>> baixarMeusConvites() {
    return chamarApi(() async {
      final resposta = await _dio.get<List<dynamic>>("/me/convites");
      return [for (final item in resposta.data ?? []) Convite.fromJson(item as Map<String, dynamic>)];
    });
  }

  Future<void> enviarAceiteDoConvite(int conviteId) {
    return chamarApi(() => _dio.post<void>("/me/convites/$conviteId/aceitar"));
  }

  Future<void> enviarRecusaDoConvite(int conviteId) {
    return chamarApi(() => _dio.post<void>("/me/convites/$conviteId/recusar"));
  }
}
