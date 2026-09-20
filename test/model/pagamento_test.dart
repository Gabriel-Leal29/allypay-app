import 'package:flutter_test/flutter_test.dart';

import 'package:allypay_app/model/auth/usuario_resumo.dart';
import 'package:allypay_app/model/pagamento/pagamento.dart';
import 'package:allypay_app/model/pagamento/status_pagamento.dart';

const _gabriel = UsuarioResumo(id: 7, nome: 'Gabriel');
const _bruna = UsuarioResumo(id: 8, nome: 'Bruna');

Pagamento _acerto({required StatusPagamento status}) {
  return Pagamento(
    id: 100,
    idLocal: 1,
    valor: 30,
    data: DateTime(2026, 9, 20),
    grupoId: 10,
    grupoNome: 'Viagem',
    pagador: _gabriel,
    recebedor: _bruna,
    status: status,
  );
}

void main() {
  group('podeEstornar', () {
    test('só quem registrou estorna', () {
      final acerto = _acerto(status: StatusPagamento.aguardandoConfirmacao);

      expect(acerto.podeEstornar(_gabriel.id), isTrue);
      expect(acerto.podeEstornar(_bruna.id), isFalse);
      expect(acerto.podeEstornar(null), isFalse);
    });

    test('confirmado por quem está no app é definitivo', () {
      expect(_acerto(status: StatusPagamento.confirmado).podeEstornar(_gabriel.id), isFalse);
    });

    test('confirmado para quem saiu do app ainda dá para corrigir', () {
      // A confirmação foi automática: não houve ninguém para conferir o valor.
      final acerto = _acerto(status: StatusPagamento.confirmado);

      expect(acerto.podeEstornar(_gabriel.id, recebedorInativo: true), isTrue);
      // Continua valendo a regra de quem registrou.
      expect(acerto.podeEstornar(_bruna.id, recebedorInativo: true), isFalse);
    });

    test('rejeitado sai do caminho do pagador', () {
      expect(_acerto(status: StatusPagamento.rejeitado).podeEstornar(_gabriel.id), isTrue);
    });
  });
}
