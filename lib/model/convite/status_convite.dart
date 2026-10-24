enum StatusConvite {
  pendente("PENDENTE", "Aguardando resposta"),
  aceito("ACEITO", "Aceito"),
  recusado("RECUSADO", "Recusado");

  const StatusConvite(this.valorApi, this.rotulo);

  final String valorApi;
  final String rotulo;

  // Status desconhecido cai em pendente: é o único que ainda pede resposta, e
  // quem decide de verdade é o servidor na hora do aceite.
  static StatusConvite deJson(Object? valor) {
    if (valor is! String) {
      return pendente;
    }
    for (final status in values) {
      if (status.valorApi == valor) {
        return status;
      }
    }
    return pendente;
  }
}
