enum EstadoSync {
  sincronizado,
  criacaoPendente,
  edicaoPendente,
  exclusaoPendente;

  bool get pendente => this != EstadoSync.sincronizado;
}
