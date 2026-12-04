import "package:allypay_app/model/notificacao/tipo_mensagem_push.dart";

class MensagemPush {
  const MensagemPush({this.titulo, this.corpo, this.tipo = TipoMensagemPush.desconhecido, this.grupoRemoto});

  final String? titulo;
  final String? corpo;
  final TipoMensagemPush tipo;

  // Id do grupo no servidor
  final int? grupoRemoto;

  factory MensagemPush.fromData({String? titulo, String? corpo, required Map<String, dynamic> data}) {
    return MensagemPush(
      titulo: titulo,
      corpo: corpo,
      tipo: TipoMensagemPush.deData(data["tipo"]),
      grupoRemoto: int.tryParse('${data['grupoId'] ?? ''}'),
    );
  }
}
