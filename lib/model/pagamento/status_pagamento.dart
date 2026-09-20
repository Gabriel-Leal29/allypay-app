enum StatusPagamento {
  aguardandoConfirmacao("AGUARDANDO_CONFIRMACAO", "Aguardando confirmação"),
  confirmado("CONFIRMADO", "Confirmado"),
  rejeitado("REJEITADO", "Rejeitado");

  const StatusPagamento(this.valorApi, this.rotulo);

  final String valorApi;
  final String rotulo;

  // Status desconhecido cai no mais conservador: não abate nada.
  static StatusPagamento deJson(Object? valor) {
    if (valor is! String) {
      return aguardandoConfirmacao;
    }
    for (final status in values) {
      if (status.valorApi == valor) {
        return status;
      }
    }
    return aguardandoConfirmacao;
  }
}
