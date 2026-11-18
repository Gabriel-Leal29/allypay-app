import "package:flutter_test/flutter_test.dart";

import "package:allypay_app/model/auth/usuario_resumo.dart";
import "package:allypay_app/model/despesa/despesa.dart";
import "package:allypay_app/model/grupo/calculadora_resumo.dart";
import "package:allypay_app/model/grupo/grupo.dart";
import "package:allypay_app/model/pagamento/pagamento.dart";
import "package:allypay_app/model/grupo/resumo_grupo.dart";
import "package:allypay_app/model/pagamento/status_pagamento.dart";

const gabriel = UsuarioResumo(id: 7, nome: "Gabriel");
const bruna = UsuarioResumo(id: 8, nome: "Bruna");
const carla = UsuarioResumo(id: 9, nome: "Carla");

Grupo _grupo(List<UsuarioResumo> participantes) {
  return Grupo(id: 10, nomeGrupo: "teste", dono: gabriel, participantes: participantes);
}

/// Dividida entre Gabriel e Bruna por padrão, o grupo da maioria dos casos.
Despesa _despesa(double valor, UsuarioResumo quemPagou, {List<UsuarioResumo> entre = const [gabriel, bruna]}) {
  return Despesa(
    id: valor.toInt(),
    descricao: "Despesa",
    valor: valor,
    data: DateTime(2026, 8, 2),
    categoria: null,
    grupoId: 10,
    grupoNome: "teste",
    pagoPor: quemPagou,
    participantesIds: [for (final pessoa in entre) pessoa.id],
  );
}

/// Confirmado por padrão: é o único status que entra na conta, então é o que
/// os casos de saldo querem na maioria das vezes.
Pagamento _pagamento(
  double valor,
  UsuarioResumo de,
  UsuarioResumo para, {
  StatusPagamento status = StatusPagamento.confirmado,
}) {
  return Pagamento(
    id: 1,
    valor: valor,
    data: DateTime(2026, 8, 2),
    grupoId: 10,
    pagador: de,
    recebedor: para,
    status: status,
  );
}

void main() {
  group("resumo", () {
    test("reproduz o grupo real: 21 + 4 entre duas pessoas", () {
      final resumo = CalculadoraResumo.resumo(
        grupo: _grupo([gabriel, bruna]),
        despesas: [_despesa(21, gabriel), _despesa(4, bruna)],
        pagamentos: const [],
      );

      expect(resumo.totalDespesas, 25);
      expect(resumo.valorPorPessoa, 12.50);
      expect(resumo.de(gabriel.id)!.pagou, 21);
      expect(resumo.de(gabriel.id)!.saldo, 8.50);
      expect(resumo.de(bruna.id)!.saldo, -8.50);
    });

    test("o acerto zera os dois lados", () {
      final resumo = CalculadoraResumo.resumo(
        grupo: _grupo([gabriel, bruna]),
        despesas: [_despesa(21, gabriel), _despesa(4, bruna)],
        pagamentos: [_pagamento(8.50, bruna, gabriel)],
      );

      expect(resumo.tudoQuitado, isTrue);
      expect(CalculadoraResumo.dividas(resumo), isEmpty);
    });

    test("arredonda meio para cima, como o BigDecimal do back", () {
      final resumo = CalculadoraResumo.resumo(
        grupo: _grupo([gabriel, bruna]),
        despesas: [_despesa(25.01, gabriel)],
        pagamentos: const [],
      );

      expect(resumo.valorPorPessoa, 12.51);
    });

    // A mesma regra do `SaldoCalculator` da API: os devedores pagam a fatia
    // HALF_UP e quem pagou fica com o resto, então a soma dos saldos dá zero.
    test("o centavo que sobra entra na fatia de quem pagou", () {
      final resumo = CalculadoraResumo.resumo(
        grupo: _grupo([gabriel, bruna, carla]),
        despesas: [
          _despesa(100, gabriel, entre: [gabriel, bruna, carla]),
        ],
        pagamentos: const [],
      );

      // Fatia do Gabriel: 100 − 66,66 = 33,34.
      expect(resumo.valorPorPessoa, 33.33);
      expect(resumo.de(gabriel.id)!.saldo, 66.66);
      expect(resumo.de(bruna.id)!.saldo, -33.33);
      expect(resumo.de(carla.id)!.saldo, -33.33);
    });

    test("quando o arredondamento sobe, a fatia de quem pagou desce", () {
      final resumo = CalculadoraResumo.resumo(
        grupo: _grupo([gabriel, bruna, carla]),
        despesas: [
          _despesa(20, gabriel, entre: [gabriel, bruna, carla]),
        ],
        pagamentos: const [],
      );

      // Devedores 6,67; fatia do Gabriel: 20 − 13,34 = 6,66.
      expect(resumo.de(gabriel.id)!.saldo, 13.34);
      expect(resumo.de(bruna.id)!.saldo, -6.67);
      expect(resumo.de(carla.id)!.saldo, -6.67);
    });

    test("sobras de várias despesas não acumulam: o grupo quita até o último centavo", () {
      final resumo = CalculadoraResumo.resumo(
        grupo: _grupo([gabriel, bruna, carla]),
        despesas: [
          for (var i = 0; i < 10; i++) _despesa(10, gabriel, entre: [gabriel, bruna, carla]),
        ],
        // Bruna e Carla devem 3,33 × 10 = 33,30 cada e pagam exatamente isso.
        pagamentos: [_pagamento(33.30, bruna, gabriel), _pagamento(33.30, carla, gabriel)],
      );

      expect(resumo.de(gabriel.id)!.saldo, 0);
      expect(resumo.tudoQuitado, isTrue);
      expect(CalculadoraResumo.dividas(resumo), isEmpty);
    });

    test("grupo sem despesa fica zerado", () {
      final resumo = CalculadoraResumo.resumo(
        grupo: _grupo([gabriel, bruna]),
        despesas: const [],
        pagamentos: const [],
      );

      expect(resumo.semDespesas, isTrue);
      expect(resumo.tudoQuitado, isTrue);
      expect(CalculadoraResumo.dividas(resumo), isEmpty);
    });
  });

  group("dividas", () {
    test("dois devedores pagam o mesmo credor", () {
      final resumo = CalculadoraResumo.resumo(
        grupo: _grupo([gabriel, bruna, carla]),
        despesas: [
          _despesa(90, gabriel, entre: [gabriel, bruna, carla]),
        ],
        pagamentos: const [],
      );

      final dividas = CalculadoraResumo.dividas(resumo);

      expect(dividas, hasLength(2));
      expect(dividas.every((d) => d.credor.id == gabriel.id), isTrue);
      expect(dividas.map((d) => d.devedor.id), [bruna.id, carla.id]);
      expect(dividas.map((d) => d.valor), [30, 30]);
    });

    test("sobra de arredondamento não trava o laço", () {
      final resumo = CalculadoraResumo.resumo(
        grupo: _grupo([gabriel, bruna, carla]),
        despesas: [
          _despesa(100, gabriel, entre: [gabriel, bruna, carla]),
        ],
        pagamentos: const [],
      );

      final dividas = CalculadoraResumo.dividas(resumo);

      expect(dividas, hasLength(2));
      expect(dividas.map((d) => d.valor), [33.33, 33.33]);
    });

    test("quem já pagou parte deve só o que falta", () {
      final resumo = CalculadoraResumo.resumo(
        grupo: _grupo([gabriel, bruna]),
        despesas: [_despesa(100, gabriel)],
        pagamentos: [_pagamento(20, bruna, gabriel)],
      );

      final dividas = CalculadoraResumo.dividas(resumo);

      expect(dividas, hasLength(1));
      expect(dividas.single.devedor.id, bruna.id);
      expect(dividas.single.valor, 30);
    });
  });

  group("rateio por despesa", () {
    // O exemplo do documento do backend: se mudar, o app deixou de bater com a API.
    test("cada despesa se divide só entre os participantes dela", () {
      final resumo = CalculadoraResumo.resumo(
        grupo: _grupo([gabriel, bruna, carla]),
        despesas: [
          _despesa(90, gabriel, entre: [gabriel, bruna, carla]),
          // A Carla entrou no grupo depois desta.
          _despesa(100, bruna, entre: [gabriel, bruna]),
        ],
        pagamentos: const [],
      );

      expect(resumo.de(gabriel.id)!.saldo, 10);
      expect(resumo.de(bruna.id)!.saldo, 20);
      expect(resumo.de(carla.id)!.saldo, -30);
    });

    test("quem entrou depois não deve nada das despesas antigas", () {
      final resumo = CalculadoraResumo.resumo(
        grupo: _grupo([gabriel, bruna, carla]),
        despesas: [_despesa(100, gabriel)],
        pagamentos: const [],
      );

      expect(resumo.de(carla.id)!.quitado, isTrue);
      expect(resumo.de(bruna.id)!.saldo, -50);
      expect(CalculadoraResumo.dividas(resumo).map((d) => d.devedor.id), [bruna.id]);
    });

    test("arredonda por despesa, não no total", () {
      // Duas de R$ 10 entre três: 3,33 + 3,33 = 6,66. Dividir o total de
      // R$ 20 daria 6,67 — um centavo diferente da API.
      final resumo = CalculadoraResumo.resumo(
        grupo: _grupo([gabriel, bruna, carla]),
        despesas: [
          _despesa(10, gabriel, entre: [gabriel, bruna, carla]),
          _despesa(10, gabriel, entre: [gabriel, bruna, carla]),
        ],
        pagamentos: const [],
      );

      // Gabriel fica com 3,34 de cada uma: 20 − 6,68 = 13,32, o que os dois devem.
      expect(resumo.de(bruna.id)!.saldo, -6.66);
      expect(resumo.de(gabriel.id)!.saldo, 13.32);
    });
  });

  // A mesma regra do `SaldoCalculator` da API: se o app contar acerto não
  // confirmado, os números daqui divergem dos de lá.
  group("só acerto confirmado abate", () {
    ResumoGrupo resumoCom(StatusPagamento status) {
      return CalculadoraResumo.resumo(
        grupo: _grupo([gabriel, bruna]),
        despesas: [_despesa(100, gabriel)],
        pagamentos: [_pagamento(50, bruna, gabriel, status: status)],
      );
    }

    test("aguardando confirmação não entra no saldo", () {
      final resumo = resumoCom(StatusPagamento.aguardandoConfirmacao);

      // Sem abater, a Bruna continua devendo os 50 da metade da despesa.
      expect(resumo.de(bruna.id)!.saldo, -50);
      expect(resumo.de(gabriel.id)!.saldo, 50);
      expect(CalculadoraResumo.dividas(resumo), hasLength(1));
    });

    test("rejeitado também não entra", () {
      final resumo = resumoCom(StatusPagamento.rejeitado);

      expect(resumo.de(bruna.id)!.saldo, -50);
      expect(CalculadoraResumo.dividas(resumo), hasLength(1));
    });

    test("confirmado zera a dívida", () {
      final resumo = resumoCom(StatusPagamento.confirmado);

      expect(resumo.de(bruna.id)!.saldo, 0);
      expect(resumo.de(gabriel.id)!.saldo, 0);
      expect(CalculadoraResumo.dividas(resumo), isEmpty);
    });
  });
}
