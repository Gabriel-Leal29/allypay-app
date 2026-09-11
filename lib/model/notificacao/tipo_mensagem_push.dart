enum TipoMensagemPush {
  despesa,
  pagamento,
  desconhecido;

  static TipoMensagemPush deData(Object? valor) => switch (valor) {
    'despesa' => despesa,
    'pagamento' => pagamento,
    _ => desconhecido,
  };
}
