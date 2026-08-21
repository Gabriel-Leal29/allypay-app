abstract final class Datas {
  static bool ehHoje(DateTime data) {
    final agora = DateTime.now();
    return data.year == agora.year &&
        data.month == agora.month &&
        data.day == agora.day;
  }

  /// Data que vai no corpo da requisição — `null` quando é "hoje".
  ///
  /// Offline o app carimba uma data para desenhar a linha, mas o relógio do
  /// aparelho pode estar num fuso à frente do servidor: perto da meia-noite o
  /// "hoje" daqui é "amanhã" lá, e o `@PastOrPresent` recusa com 400. Sem o
  /// campo, quem decide o dia é o servidor.
  static DateTime? paraEnvio(DateTime data) => ehHoje(data) ? null : data;
}
