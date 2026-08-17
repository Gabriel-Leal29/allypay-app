import 'package:flutter_test/flutter_test.dart';

import 'package:allypay_app/model/auth/usuario_resumo.dart';
import 'package:allypay_app/model/despesa/despesa.dart';
import 'package:allypay_app/model/grupo/calculadora_resumo.dart';
import 'package:allypay_app/model/grupo/grupo.dart';
import 'package:allypay_app/model/pagamento/pagamento.dart';

const gabriel = UsuarioResumo(id: 7, nome: 'Gabriel');
const bruna = UsuarioResumo(id: 8, nome: 'Bruna');
const carla = UsuarioResumo(id: 9, nome: 'Carla');

Grupo _grupo(List<UsuarioResumo> participantes) {
  return Grupo(
    id: 10,
    nomeGrupo: 'teste',
    dono: gabriel,
    participantes: participantes,
  );
}

Despesa _despesa(double valor, UsuarioResumo quemPagou) {
  return Despesa(
    id: valor.toInt(),
    descricao: 'Despesa',
    valor: valor,
    data: DateTime(2026, 8, 2),
    categoria: null,
    grupoId: 10,
    grupoNome: 'teste',
    pagoPor: quemPagou,
  );
}

Pagamento _pagamento(double valor, UsuarioResumo de, UsuarioResumo para) {
  return Pagamento(
    id: 1,
    valor: valor,
    data: DateTime(2026, 8, 2),
    grupoId: 10,
    grupoNome: 'teste',
    pagador: de,
    recebedor: para,
  );
}

void main() {
  group('resumo', () {
    test('reproduz o grupo real: 21 + 4 entre duas pessoas', () {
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

    test('o acerto zera os dois lados', () {
      final resumo = CalculadoraResumo.resumo(
        grupo: _grupo([gabriel, bruna]),
        despesas: [_despesa(21, gabriel), _despesa(4, bruna)],
        pagamentos: [_pagamento(8.50, bruna, gabriel)],
      );

      expect(resumo.tudoQuitado, isTrue);
      expect(CalculadoraResumo.dividas(resumo), isEmpty);
    });

    test('arredonda meio para cima, como o BigDecimal do back', () {
      final resumo = CalculadoraResumo.resumo(
        grupo: _grupo([gabriel, bruna]),
        despesas: [_despesa(25.01, gabriel)],
        pagamentos: const [],
      );

      expect(resumo.valorPorPessoa, 12.51);
    });

    test('divisão que não fecha deixa o centavo de sobra', () {
      final resumo = CalculadoraResumo.resumo(
        grupo: _grupo([gabriel, bruna, carla]),
        despesas: [_despesa(100, gabriel)],
        pagamentos: const [],
      );

      expect(resumo.valorPorPessoa, 33.33);
      expect(resumo.de(gabriel.id)!.saldo, 66.67);
      expect(resumo.de(bruna.id)!.saldo, -33.33);
    });

    test('grupo sem despesa fica zerado', () {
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

  group('dividas', () {
    test('dois devedores pagam o mesmo credor', () {
      final resumo = CalculadoraResumo.resumo(
        grupo: _grupo([gabriel, bruna, carla]),
        despesas: [_despesa(90, gabriel)],
        pagamentos: const [],
      );

      final dividas = CalculadoraResumo.dividas(resumo);

      expect(dividas, hasLength(2));
      expect(dividas.every((d) => d.credor.id == gabriel.id), isTrue);
      expect(dividas.map((d) => d.devedor.id), [bruna.id, carla.id]);
      expect(dividas.map((d) => d.valor), [30, 30]);
    });

    test('sobra de arredondamento não trava o laço', () {
      final resumo = CalculadoraResumo.resumo(
        grupo: _grupo([gabriel, bruna, carla]),
        despesas: [_despesa(100, gabriel)],
        pagamentos: const [],
      );

      final dividas = CalculadoraResumo.dividas(resumo);

      expect(dividas, hasLength(2));
      expect(dividas.map((d) => d.valor), [33.33, 33.33]);
    });

    test('quem já pagou parte deve só o que falta', () {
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
}
