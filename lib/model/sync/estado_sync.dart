enum EstadoSync {
  sincronizado,
  criacaoPendente,
  edicaoPendente,
  exclusaoPendente,
  confirmacaoPendente,
  rejeicaoPendente;

  bool get pendente => this != EstadoSync.sincronizado;
}
