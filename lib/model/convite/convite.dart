import "package:allypay_app/core/utils/json_parse.dart";
import "package:allypay_app/model/auth/usuario_resumo.dart";
import "package:allypay_app/model/convite/status_convite.dart";

/// Convite para entrar num grupo. Diferente do resto do app, não tem `idLocal`:
/// convite não é gravado no cache — ele só existe enquanto não for respondido,
/// e responder exige servidor.
class Convite {
  const Convite({
    required this.id,
    required this.grupoId,
    required this.grupoNome,
    required this.convidado,
    required this.convidadoPor,
    this.status = StatusConvite.pendente,
    this.criadoEm,
  });

  final int id;
  final int grupoId;
  final String grupoNome;

  /// Quem foi convidado — o que interessa na resposta do convite enviado.
  final UsuarioResumo convidado;

  /// Quem convidou — o que interessa na lista de quem recebeu.
  final UsuarioResumo convidadoPor;

  final StatusConvite status;
  final DateTime? criadoEm;

  factory Convite.fromJson(Map<String, dynamic> json) {
    return Convite(
      id: JsonParse.inteiro(json["id"]),
      grupoId: JsonParse.inteiro(json["grupoId"]),
      grupoNome: json["grupoNome"] as String? ?? "",
      convidado: UsuarioResumo.fromJson(json["convidado"] as Map<String, dynamic>),
      convidadoPor: UsuarioResumo.fromJson(json["convidadoPor"] as Map<String, dynamic>),
      status: StatusConvite.deJson(json["status"]),
      // Instante ISO-8601 com fuso, diferente das datas "YYYY-MM-DD" do resto.
      criadoEm: DateTime.tryParse(json["criadoEm"] as String? ?? ""),
    );
  }
}
