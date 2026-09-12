import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:allypay_app/database/app_database.dart';
import 'package:allypay_app/database/repository/despesa_repository.dart';
import 'package:allypay_app/database/repository/grupo_repository.dart';
import 'package:allypay_app/model/auth/usuario_resumo.dart';
import 'package:allypay_app/model/despesa/categoria.dart';
import 'package:allypay_app/model/despesa/despesa.dart';
import 'package:allypay_app/model/pagina.dart';
import 'package:allypay_app/model/sync/estado_sync.dart';
import 'package:allypay_app/service/despesa_service.dart';
import 'package:allypay_app/service/api/despesa_api.dart';

const _grupoRemoto = 10;

class _DespesaApiFake extends DespesaApi {
  _DespesaApiFake() : super(Dio());

  List<Despesa> resposta = const [];

  @override
  Future<Pagina<Despesa>> baixarPaginaDeDespesas(int grupoId, {int page = 0, int size = 20}) {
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

Despesa _despesa(int id, String descricao, {DateTime? data}) {
  return Despesa(
    id: id,
    descricao: descricao,
    valor: 25.50,
    data: data ?? DateTime(2026, 8, 2),
    categoria: Categoria.mercado,
    grupoId: _grupoRemoto,
    grupoNome: 'Viagem',
    pagoPor: const UsuarioResumo(id: 7, nome: 'Gabriel'),
    participantesIds: const [7, 8],
  );
}

void main() {
  late AppDatabase db;
  late _DespesaApiFake api;
  late DespesaService service;
  late int grupoLocal;

  setUp(() {
    db = AppDatabase.paraTeste(NativeDatabase.memory());
    api = _DespesaApiFake();
    service = DespesaService(api, DespesaRepository(db), GrupoRepository(db));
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

  test('sem o grupo em cache, nada é gravado e nada quebra', () async {
    api.resposta = [_despesa(1, 'Gasolina')];

    await service.sincronizar(grupoLocal);

    expect(await db.select(db.despesas).get(), isEmpty);
    expect(await service.lerCache(grupoLocal), isEmpty);
  });

  test('sincronizar grava as despesas do grupo', () async {
    grupoLocal = await cadastrarGrupo();
    api.resposta = [_despesa(1, 'Gasolina'), _despesa(2, 'Mercado')];

    await service.sincronizar(grupoLocal);
    final cache = await service.lerCache(grupoLocal);

    expect(cache.map((d) => d.descricao), containsAll(['Gasolina', 'Mercado']));
    expect(cache.first.categoria, Categoria.mercado);
    expect(cache.first.pagoPor.nome, 'Gabriel');
    // Quem divide vem junto: é o que o saldo offline usa para ratear.
    expect(cache.first.participantesIds, [7, 8]);
  });

  test('o nome do grupo vem do cache de grupos, não da despesa', () async {
    grupoLocal = await cadastrarGrupo();
    api.resposta = [_despesa(1, 'Gasolina')];
    await service.sincronizar(grupoLocal);

    await (db.update(
      db.grupos,
    )..where((g) => g.idLocal.equals(grupoLocal))).write(const GruposCompanion(nomeGrupo: Value('Viagem de férias')));

    final cache = await service.lerCache(grupoLocal);
    expect(cache.single.grupoNome, 'Viagem de férias');
  });

  test('despesa que sumiu da API sai do cache', () async {
    grupoLocal = await cadastrarGrupo();
    api.resposta = [_despesa(1, 'Gasolina'), _despesa(2, 'Mercado')];
    await service.sincronizar(grupoLocal);

    api.resposta = [_despesa(1, 'Gasolina')];
    await service.sincronizar(grupoLocal);

    final cache = await service.lerCache(grupoLocal);
    expect(cache.map((d) => d.id), [1]);
  });

  test('despesa pendente de envio sobrevive à sincronização', () async {
    grupoLocal = await cadastrarGrupo();
    await db
        .into(db.despesas)
        .insert(
          DespesasCompanion.insert(
            grupoLocal: grupoLocal,
            descricao: 'Lançada offline',
            valor: 10,
            data: DateTime(2026, 8, 3),
            pagoPorId: 7,
            pagoPorNome: 'Gabriel',
            estadoSync: EstadoSync.criacaoPendente,
          ),
        );

    api.resposta = [_despesa(1, 'Gasolina')];
    await service.sincronizar(grupoLocal);

    final linhas = await db.select(db.despesas).get();
    expect(linhas, hasLength(2));
    expect(linhas.where((d) => d.estadoSync == EstadoSync.criacaoPendente), hasLength(1));
  });

  test('cache sai na mesma ordem da API: mais recente primeiro', () async {
    grupoLocal = await cadastrarGrupo();
    api.resposta = [
      _despesa(1, 'Antiga', data: DateTime(2026, 7, 20)),
      _despesa(2, 'Nova', data: DateTime(2026, 8, 10)),
      _despesa(3, 'Do meio', data: DateTime(2026, 8, 1)),
    ];

    await service.sincronizar(grupoLocal);

    final cache = await service.lerCache(grupoLocal);
    expect(cache.map((d) => d.descricao), ['Nova', 'Do meio', 'Antiga']);
  });

  test('despesa de outro grupo não aparece na lista', () async {
    grupoLocal = await cadastrarGrupo();
    final outroLocal = await db
        .into(db.grupos)
        .insert(
          GruposCompanion.insert(
            idRemoto: const Value(11),
            nomeGrupo: 'República',
            estadoSync: EstadoSync.sincronizado,
          ),
        );
    await db
        .into(db.despesas)
        .insert(
          DespesasCompanion.insert(
            idRemoto: const Value(99),
            grupoLocal: outroLocal,
            descricao: 'Aluguel',
            valor: 900,
            data: DateTime(2026, 8, 1),
            pagoPorId: 8,
            pagoPorNome: 'Bruna',
            estadoSync: EstadoSync.sincronizado,
          ),
        );

    api.resposta = [_despesa(1, 'Gasolina')];
    await service.sincronizar(grupoLocal);

    final cache = await service.lerCache(grupoLocal);
    expect(cache.map((d) => d.descricao), ['Gasolina']);
  });
}
