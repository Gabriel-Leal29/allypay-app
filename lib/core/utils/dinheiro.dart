abstract final class Dinheiro {
  static int centavos(double reais) => (reais * 100).round();

  static double reais(int centavos) => centavos / 100;

  static int somar(Iterable<double> valores) =>
      valores.fold(0, (acumulado, valorASomar) => acumulado + centavos(valorASomar));

  /// Divisão com arredondamento "meio para cima", igual ao HALF_UP do back.
  static int dividirMeioAcima(int total, int quantidade) =>
      quantidade == 0 ? 0 : (total + quantidade ~/ 2) ~/ quantidade;
}
