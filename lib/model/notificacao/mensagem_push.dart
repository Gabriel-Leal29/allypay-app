/// Notificação recebida, já sem o tipo do SDK.
class MensagemPush {
  const MensagemPush({this.titulo, this.corpo, this.grupoRemoto});

  final String? titulo;
  final String? corpo;

  /// Id do grupo No servidor
  final int? grupoRemoto;

  factory MensagemPush.fromData({String? titulo, String? corpo, required Map<String, dynamic> data}) {
    return MensagemPush(titulo: titulo, corpo: corpo, grupoRemoto: int.tryParse('${data['grupoId'] ?? ''}'));
  }
}
