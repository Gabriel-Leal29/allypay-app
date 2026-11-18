import "dart:math";

import "package:allypay_app/core/utils/dinheiro.dart";
import "package:allypay_app/model/auth/usuario_resumo.dart";
import "package:allypay_app/model/despesa/despesa.dart";
import "package:allypay_app/model/grupo/divida.dart";
import "package:allypay_app/model/grupo/grupo.dart";
import "package:allypay_app/model/grupo/resumo_grupo.dart";
import "package:allypay_app/model/pagamento/pagamento.dart";

/// Refaz no app a conta que o backend faz em `SaldoCalculator`, para o resumo
/// continuar de pé offline e já contar a despesa que ainda não subiu.
///
/// O rateio é **por despesa**: cada uma se divide só entre os participantes
/// dela, então quem entrou no grupo depois não paga pelas antigas.
abstract final class CalculadoraResumo {
  static ResumoGrupo resumo({
    required Grupo grupo,
    required List<Despesa> despesas,
    required List<Pagamento> pagamentos,
  }) {
    final participantes = grupo.participantes;
    final total = Dinheiro.somar(despesas.map((d) => d.valor)); //total em centavos

    return ResumoGrupo(
      totalDespesas: Dinheiro.reais(total),
      valorPorPessoa: Dinheiro.reais(Dinheiro.dividirMeioAcima(total, participantes.length)),
      participantes: [for (final pessoa in participantes) _linhaDe(pessoa, despesas, pagamentos)],
    );
  }

  /// Saldo de uma pessoa só, sem montar o resumo inteiro — é o que o dashboard
  /// precisa de cada grupo.
  static double saldoDe({
    required int usuarioId,
    required Grupo grupo,
    required List<Despesa> despesas,
    required List<Pagamento> pagamentos,
  }) {
    final linha = resumo(grupo: grupo, despesas: despesas, pagamentos: pagamentos).de(usuarioId);
    return linha?.saldo ?? 0;
  }

  /// Transferências mínimas, na mesma ordem do backend: credores e devedores
  /// ordenados por id e casados dois a dois pelo menor valor.
  static List<Divida> dividas(ResumoGrupo resumo) {
    final credores = <_Conta>[];
    final devedores = <_Conta>[];

    for (final linha in resumo.participantes) {
      final saldo = Dinheiro.centavos(linha.saldo);
      if (saldo > 0) {
        credores.add(_Conta(linha.usuario, saldo));
      }
      if (saldo < 0) {
        devedores.add(_Conta(linha.usuario, -saldo));
      }
    }

    credores.sort(_porId);
    devedores.sort(_porId);

    final dividas = <Divida>[];
    var i = 0;
    var j = 0;
    while (i < devedores.length && j < credores.length) {
      final valor = min(devedores[i].valor, credores[j].valor);

      dividas.add(Divida(devedor: devedores[i].usuario, credor: credores[j].usuario, valor: Dinheiro.reais(valor)));

      devedores[i].valor -= valor;
      credores[j].valor -= valor;
      if (devedores[i].valor == 0) {
        i++;
      }
      if (credores[j].valor == 0) {
        j++;
      }
    }
    return dividas;
  }

  static ParticipanteResumo _linhaDe(UsuarioResumo pessoa, List<Despesa> despesas, List<Pagamento> pagamentos) {
    final despesasPagas = Dinheiro.somar(despesas.where((d) => d.pagoPor.id == pessoa.id).map((d) => d.valor));

    var minhaParte = 0;
    for (final despesa in despesas) {
      // verifica se o usuario pertence a aquela despesa
      if (!despesa.divide(pessoa.id)) {
        continue;
      }

      minhaParte += _fatiaDe(pessoa, despesa);
    }

    final pagamentosConfirmados = pagamentos.where((p) => p.abateDivida);
    final pagamentosFeitos = Dinheiro.somar(
      pagamentosConfirmados.where((p) => p.pagador.id == pessoa.id).map((p) => p.valor), // pagamentos q ela pagou
    );
    final pagamentosRecebidos = Dinheiro.somar(
      pagamentosConfirmados.where((p) => p.recebedor.id == pessoa.id).map((p) => p.valor), // pagamentos q ela recebeu
    );

    return ParticipanteResumo(
      usuario: pessoa,
      pagou: Dinheiro.reais(despesasPagas),
      saldo: Dinheiro.reais(despesasPagas - minhaParte + pagamentosFeitos - pagamentosRecebidos),
    );
  }

  /// Fatia da pessoa na despesa, em centavos. Divide sempre pelos participantes
  /// **desta** despesa. Os devedores pagam a fatia meio para cima; quem pagou
  /// fica com o resto e absorve a diferença do arredondamento, para mais ou para
  /// menos. Assim a soma dos saldos dá zero, igual ao `SaldoCalculator` da API.
  static int _fatiaDe(UsuarioResumo pessoa, Despesa despesa) {
    final total = Dinheiro.centavos(despesa.valor);
    final quantidade = despesa.participantesIds.length;
    final fatia = Dinheiro.dividirMeioAcima(total, quantidade);
    if (despesa.pagoPor.id != pessoa.id) {
      return fatia;
    }
    return total - fatia * (quantidade - 1);
  }

  static int _porId(_Conta a, _Conta b) => a.usuario.id.compareTo(b.usuario.id);
}

class _Conta {
  _Conta(this.usuario, this.valor);

  final UsuarioResumo usuario;
  int valor;
}
