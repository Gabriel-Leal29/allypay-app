import "package:dio/dio.dart";
import "package:drift/drift.dart" show Value;
import "package:drift/native.dart";
import "package:flutter_test/flutter_test.dart";

import "package:allypay_app/database/app_database.dart";
import "package:allypay_app/database/repository/grupo_repository.dart";
import "package:allypay_app/database/repository/pagamento_repository.dart";
import "package:allypay_app/model/auth/usuario_resumo.dart";
import "package:allypay_app/model/pagamento/pagamento.dart";
import "package:allypay_app/model/pagamento/status_pagamento.dart";
import "package:allypay_app/model/pagina.dart";
import "package:allypay_app/model/sync/estado_sync.dart";
import "package:allypay_app/providers/pagamentos_provider.dart";
import "package:allypay_app/service/api/pagamento_api.dart";
import "package:allypay_app/service/pagamento_service.dart";

const _grupoRemoto = 10;
const _gabriel = UsuarioResumo(id: 7, nome: "Gabriel");
const _bruna = UsuarioResumo(id: 8, nome: "Bruna");

class _PagamentoApiFake extends PagamentoApi {
  _PagamentoApiFake() : super(Dio());

  List<Pagamento> resposta = const [];

  @override
  Future<Pagina<Pagamento>> baixarPaginaDePagamentos(int grupoId, {int page = 0, int size = 20}) async {
    return Pagina(
      content: resposta,
      page: page,
      size: size,
      totalElements: resposta.length,
      totalPages: 1,
      first: true,
      last: true,
    );
  }

  @override
  Future<Pagamento> enviarRejeicaoDePagamento(int grupoId, int pagamentoId) async {
    return resposta.firstWhere((p) => p.id == pagamentoId).copyWith(status: StatusPagamento.rejeitado);
  }
}

/// A Bruna pagou o Gabriel: quem decide é ele, que está logado no aparelho.
Pagamento _acerto(int id, StatusPagamento status) {
  return Pagamento(
    id: id,
    valor: 20,
    data: DateTime(2026, 9, 20),
    grupoId: _grupoRemoto,
    grupoNome: "Viagem",
    pagador: _bruna,
    recebedor: _gabriel,
    status: status,
  );
}

void main() {
  late AppDatabase db;
  late _PagamentoApiFake api;
  late PagamentosProvider provider;

  setUp(() async {
    db = AppDatabase.paraTeste(NativeDatabase.memory());
    api = _PagamentoApiFake();

    final grupoLocal = await db
        .into(db.grupos)
        .insert(
          GruposCompanion.insert(
            idRemoto: const Value(_grupoRemoto),
            usuarioId: _gabriel.id,
            nomeGrupo: "Viagem",
            estadoSync: EstadoSync.sincronizado,
          ),
        );

    provider = PagamentosProvider(
      PagamentoService(api, PagamentoRepository(db), GrupoRepository(db)),
      grupoLocal,
      _gabriel,
    );
  });
  tearDown(() => db.close());

  group("aviso de acertos fora do saldo", () {
    test("conta só o que espera confirmação", () async {
      api.resposta = [
        _acerto(1, StatusPagamento.aguardandoConfirmacao),
        _acerto(2, StatusPagamento.confirmado),
        _acerto(3, StatusPagamento.rejeitado),
      ];

      await provider.carregar();

      // O confirmado já entrou no saldo e o rejeitado nunca vai entrar: nenhum
      // dos dois está esperando nada.
      expect(provider.naoContabilizados, 1);
    });

    test("rejeitar tira o acerto do aviso na hora", () async {
      api.resposta = [
        _acerto(1, StatusPagamento.aguardandoConfirmacao),
        _acerto(2, StatusPagamento.aguardandoConfirmacao),
      ];
      await provider.carregar();
      expect(provider.naoContabilizados, 2);

      await provider.rejeitarPagamento(provider.pagamentos.firstWhere((p) => p.id == 2));

      expect(provider.naoContabilizados, 1);
    });
  });
}
