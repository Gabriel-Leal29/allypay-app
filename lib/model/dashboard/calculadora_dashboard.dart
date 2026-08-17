import 'package:allypay_app/core/utils/dinheiro.dart';
import 'package:allypay_app/model/dashboard/dashboard_resumo.dart';
import 'package:allypay_app/model/despesa/despesa.dart';
import 'package:allypay_app/model/grupo/calculadora_resumo.dart';
import 'package:allypay_app/model/grupo/grupo.dart';
import 'package:allypay_app/model/pagamento/pagamento.dart';

typedef DadosDoGrupo = ({
  Grupo grupo,
  List<Despesa> despesas,
  List<Pagamento> pagamentos,
});

/// Espelha o `DashboardService` da API
abstract final class CalculadoraDashboard {
  static const _ultimasDespesas = 5;

  static DashboardResumo calcular({
    required int usuarioId,
    required List<DadosDoGrupo> grupos,
  }) {
    var gasto = 0;
    var aReceber = 0;
    var aPagar = 0;
    final despesas = <Despesa>[];

    for (final dados in grupos) {
      despesas.addAll(dados.despesas);

      // Quitação é acerto de dívida, não gasto: fora da conta.
      gasto += Dinheiro.somar(
        dados.despesas
            .where((d) => d.pagoPor.id == usuarioId)
            .map((d) => d.valor),
      );

      final saldo = Dinheiro.centavos(
        CalculadoraResumo.saldoDe(
          usuarioId: usuarioId,
          grupo: dados.grupo,
          despesas: dados.despesas,
          pagamentos: dados.pagamentos,
        ),
      );
      if (saldo > 0) aReceber += saldo;
      if (saldo < 0) aPagar += -saldo;
    }

    despesas.sort(Despesa.maisRecentePrimeiro);

    return DashboardResumo(
      totalGasto: Dinheiro.reais(gasto),
      totalAReceber: Dinheiro.reais(aReceber),
      totalAPagar: Dinheiro.reais(aPagar),
      saldoGeral: Dinheiro.reais(aReceber - aPagar),
      quantidadeGrupos: grupos.length,
      ultimasDespesas: despesas.take(_ultimasDespesas).toList(),
    );
  }

}
