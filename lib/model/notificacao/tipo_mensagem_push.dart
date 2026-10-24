enum TipoMensagemPush {
  despesa,
  pagamento,

  /// Chega antes de a pessoa entrar no grupo: é o único tipo que **não** fala
  /// de um grupo que ela já pode ver.
  convite,
  desconhecido;

  static TipoMensagemPush deData(Object? valor) => switch (valor) {
    "despesa" => despesa,
    "pagamento" => pagamento,
    "convite" => convite,
    _ => desconhecido,
  };
}
