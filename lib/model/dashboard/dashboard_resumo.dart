import 'package:allypay_app/core/utils/json_parse.dart';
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

  factory DashboardResumo.fromJson(Map<String, dynamic> json) {
    final despesas = json['ultimasDespesas'] as List<dynamic>? ?? const [];
    return DashboardResumo(
      totalGasto: JsonParse.decimal(json['totalGasto']),
      totalAReceber: JsonParse.decimal(json['totalAReceber']),
      totalAPagar: JsonParse.decimal(json['totalAPagar']),
      saldoGeral: JsonParse.decimal(json['saldoGeral']),
      quantidadeGrupos: JsonParse.inteiro(json['quantidadeGrupos']),
      ultimasDespesas: despesas
          .map((e) => Despesa.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
