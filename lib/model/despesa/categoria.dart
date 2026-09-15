enum Categoria {
  alimentacao('ALIMENTACAO', 'Alimentação', '🍽️'),
  transporte('TRANSPORTE', 'Transporte', '🚗'),
  moradia('MORADIA', 'Moradia', '🏠'),
  lazer('LAZER', 'Lazer', '🎉'),
  mercado('MERCADO', 'Mercado', '🛒'),
  contas('CONTAS', 'Contas', '🧾'),
  saude('SAUDE', 'Saúde', '🏥'),
  outros('OUTROS', 'Outros', '📦');

  const Categoria(this.valorApi, this.rotulo, this.emoji);

  final String valorApi;
  final String rotulo;
  final String emoji;

  static Categoria? deJson(Object? valor) {
    if (valor is! String) {
      return null;
    }
    for (final categoria in values) {
      if (categoria.valorApi == valor) {
        return categoria;
      }
    }
    return outros;
  }
}
