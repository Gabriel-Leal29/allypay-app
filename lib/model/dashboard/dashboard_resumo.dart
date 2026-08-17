import 'package:allypay_app/model/despesa/despesa.dart';

class DashboardResumo {
  const DashboardResumo({
    required this.totalGasto,
    required this.totalAReceber,
    required this.totalAPagar,
    required this.saldoGeral,
    required this.quantidadeGrupos,
    required this.ultimasDespesas,
  });

  /// Quanto o usuário pagou no total.
  final double totalGasto;

  final double totalAReceber;
  final double totalAPagar;

  /// `totalAReceber - totalAPagar`: positivo = tem a receber, negativo = deve.
  final double saldoGeral;

  final int quantidadeGrupos;
  final List<Despesa> ultimasDespesas;

  /// Usuário sem nenhum grupo ainda — o dashboard mostra o empty state.
  bool get vazio => quantidadeGrupos == 0;

}
