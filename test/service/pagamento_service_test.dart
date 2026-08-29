import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:allypay_app/database/app_database.dart';
import 'package:allypay_app/database/repository/pagamento_repository.dart';
import 'package:allypay_app/database/repository/grupo_repository.dart';
import 'package:allypay_app/model/auth/usuario_resumo.dart';
import 'package:allypay_app/model/pagamento/pagamento.dart';
import 'package:allypay_app/model/pagina.dart';
import 'package:allypay_app/model/sync/estado_sync.dart';
import 'package:allypay_app/service/pagamento_service.dart';
import 'package:allypay_app/service/api/pagamento_api.dart';

const _grupoRemoto = 10;

class _PagamentoApiFake extends PagamentoApi {
  _PagamentoApiFake() : super(Dio());

  List<Pagamento> resposta = const [];

  @override
  Future<Pagina<Pagamento>> baixarPaginaDePagamentos(
    int grupoId, {
    int page = 0,
    int size = 20,
  }) {
    return Future.value(
      Pagina(
        content: resposta,
        page: page,
        size: size,
        totalElements: resposta.length,
        totalPages: 1,
        first: true,
        last: true,
      ),
    );
  }
}

Pagamento _pagamento(int id, {double valor = 8.50}) {
  return Pagamento(
    id: id,
    valor: valor,
    data: DateTime(2026, 8, 2),
    grupoId: _grupoRemoto,
    grupoNome: 'Viagem',
    pagador: const UsuarioResumo(id: 8, nome: 'Bruna'),
    recebedor: const UsuarioResumo(id: 7, nome: 'Gabriel'),
  );
}

void main() {
  late AppDatabase db;
  late _PagamentoApiFake api;
  late PagamentoService service;
  late int grupoLocal;

  setUp(() {
    db = AppDatabase.paraTeste(NativeDatabase.memory());
    api = _PagamentoApiFake();
    service = PagamentoService(
      api,
      PagamentoRepository(db),
      GrupoRepository(db),
    );
    // Id local que não existe: representa "grupo fora do cache".
    grupoLocal = 999;
  });
  tearDown(() => db.close());

  Future<int> cadastrarGrupo() {
    return db
        .into(db.grupos)
        .insert(
          GruposCompanion.insert(
            idRemoto: const Value(_grupoRemoto),
            nomeGrupo: 'Viagem',
            estadoSync: EstadoSync.sincronizado,
          ),
        );
  }

  test('sincronizar grava os acertos com pagador e recebedor', () async {
    grupoLocal = await cadastrarGrupo();
    api.resposta = [_pagamento(1)];

    await service.sincronizar(grupoLocal);
    final cache = await service.lerCache(grupoLocal);

    expect(cache, hasLength(1));
    expect(cache.single.valor, 8.50);
    expect(cache.single.pagador.nome, 'Bruna');
    expect(cache.single.recebedor.nome, 'Gabriel');
    expect(cache.single.grupoNome, 'Viagem');
  });

  test('acerto estornado no servidor sai do cache', () async {
    grupoLocal = await cadastrarGrupo();
    api.resposta = [_pagamento(1), _pagamento(2)];
    await service.sincronizar(grupoLocal);

    api.resposta = [_pagamento(1)];
    await service.sincronizar(grupoLocal);

    final cache = await service.lerCache(grupoLocal);
    expect(cache.map((p) => p.id), [1]);
  });

  test('acerto pendente de envio sobrevive à sincronização', () async {
    grupoLocal = await cadastrarGrupo();
    await db
        .into(db.pagamentos)
        .insert(
          PagamentosCompanion.insert(
            grupoLocal: grupoLocal,
            valor: 30,
            data: DateTime(2026, 8, 3),
            pagadorId: 7,
            pagadorNome: 'Gabriel',
            recebedorId: 8,
            recebedorNome: 'Bruna',
            estadoSync: EstadoSync.criacaoPendente,
          ),
        );

    api.resposta = [_pagamento(1)];
    await service.sincronizar(grupoLocal);

    expect(await db.select(db.pagamentos).get(), hasLength(2));
  });
}
