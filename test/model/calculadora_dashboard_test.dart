import 'package:flutter_test/flutter_test.dart';

import 'package:allypay_app/model/auth/usuario_resumo.dart';
import 'package:allypay_app/model/dashboard/calculadora_dashboard.dart';
import 'package:allypay_app/model/despesa/despesa.dart';
import 'package:allypay_app/model/grupo/grupo.dart';
import 'package:allypay_app/model/pagamento/pagamento.dart';
import 'package:allypay_app/model/pagamento/status_pagamento.dart';

const gabriel = UsuarioResumo(id: 7, nome: 'Gabriel');
const bruna = UsuarioResumo(id: 8, nome: 'Bruna');

Grupo _grupo(int id, String nome) {
  return Grupo(id: id, nomeGrupo: nome, dono: gabriel, participantes: const [gabriel, bruna]);
}

Despesa _despesa(int id, double valor, UsuarioResumo quemPagou, {DateTime? data, int grupoId = 10}) {
  return Despesa(
    id: id,
    descricao: 'Despesa $id',
    valor: valor,
    data: data ?? DateTime(2026, 8, 2),
    categoria: null,
    grupoId: grupoId,
    grupoNome: 'Grupo $grupoId',
    pagoPor: quemPagou,
    participantesIds: [gabriel.id, bruna.id],
  );
}

DadosDoGrupo _dados(Grupo grupo, {List<Despesa> despesas = const [], List<Pagamento> pagamentos = const []}) {
  return (grupo: grupo, despesas: despesas, pagamentos: pagamentos);
}

void main() {
  test('sem grupo nenhum fica zerado', () {
    final dashboard = CalculadoraDashboard.calcular(usuarioId: gabriel.id, grupos: const []);

    expect(dashboard.vazio, isTrue);
    expect(dashboard.totalGasto, 0);
    expect(dashboard.saldoGeral, 0);
    expect(dashboard.ultimasDespesas, isEmpty);
  });

  test('soma o desembolso do usuário, não o total do grupo', () {
    final dashboard = CalculadoraDashboard.calcular(
      usuarioId: gabriel.id,
      grupos: [
        _dados(_grupo(10, 'Viagem'), despesas: [_despesa(1, 21, gabriel), _despesa(2, 4, bruna)]),
      ],
    );

    expect(dashboard.totalGasto, 21);
    expect(dashboard.totalAReceber, 8.50);
    expect(dashboard.totalAPagar, 0);
    expect(dashboard.saldoGeral, 8.50);
    expect(dashboard.quantidadeGrupos, 1);
  });

  test('a receber e a pagar não se anulam entre grupos', () {
    final dashboard = CalculadoraDashboard.calcular(
      usuarioId: gabriel.id,
      grupos: [
        // Gabriel pagou tudo: tem 50 a receber.
        _dados(_grupo(10, 'Viagem'), despesas: [_despesa(1, 100, gabriel)]),
        // Bruna pagou tudo: Gabriel deve 20.
        _dados(_grupo(11, 'República'), despesas: [_despesa(2, 40, bruna, grupoId: 11)]),
      ],
    );

    expect(dashboard.totalAReceber, 50);
    expect(dashboard.totalAPagar, 20);
    expect(dashboard.saldoGeral, 30);
    expect(dashboard.quantidadeGrupos, 2);
  });

  test('acerto muda o saldo mas não entra no total gasto', () {
    final dashboard = CalculadoraDashboard.calcular(
      usuarioId: bruna.id,
      grupos: [
        _dados(
          _grupo(10, 'Viagem'),
          despesas: [_despesa(1, 100, gabriel)],
          pagamentos: [
            Pagamento(
              id: 1,
              valor: 50,
              data: DateTime(2026, 8, 3),
              grupoId: 10,
              grupoNome: 'Viagem',
              pagador: bruna,
              recebedor: gabriel,
              // Só confirmado abate: o caso testa exatamente o saldo abatido.
              status: StatusPagamento.confirmado,
            ),
          ],
        ),
      ],
    );

    expect(dashboard.totalGasto, 0);
    expect(dashboard.totalAPagar, 0);
    expect(dashboard.saldoGeral, 0);
  });

  test('últimas despesas atravessam grupos, mais recente primeiro', () {
    final dashboard = CalculadoraDashboard.calcular(
      usuarioId: gabriel.id,
      grupos: [
        _dados(
          _grupo(10, 'Viagem'),
          despesas: [
            _despesa(1, 10, gabriel, data: DateTime(2026, 7, 1)),
            _despesa(2, 10, gabriel, data: DateTime(2026, 8, 10)),
          ],
        ),
        _dados(_grupo(11, 'República'), despesas: [_despesa(3, 10, gabriel, data: DateTime(2026, 8, 5), grupoId: 11)]),
      ],
    );

    expect(dashboard.ultimasDespesas.map((d) => d.id), [2, 3, 1]);
  });

  test('mostra no máximo cinco despesas', () {
    final dashboard = CalculadoraDashboard.calcular(
      usuarioId: gabriel.id,
      grupos: [
        _dados(
          _grupo(10, 'Viagem'),
          despesas: [for (var i = 1; i <= 8; i++) _despesa(i, 10, gabriel, data: DateTime(2026, 8, i))],
        ),
      ],
    );

    expect(dashboard.ultimasDespesas, hasLength(5));
    expect(dashboard.ultimasDespesas.first.id, 8);
  });
}
