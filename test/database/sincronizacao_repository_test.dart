import "package:drift/drift.dart" show Value;
import "package:drift/native.dart";
import "package:flutter_test/flutter_test.dart";

import "package:allypay_app/database/app_database.dart";
import "package:allypay_app/database/repository/sincronizacao_repository.dart";
import "package:allypay_app/model/sync/estado_sync.dart";

const _gabriel = 7;
const _bruna = 8;

void main() {
  late AppDatabase db;
  late SincronizacaoRepository repository;

  setUp(() {
    db = AppDatabase.paraTeste(NativeDatabase.memory());
    repository = SincronizacaoRepository(db);
  });
  tearDown(() => db.close());

  /// Um grupo com participante, despesa (com quem divide) e acerto dentro.
  Future<int> encherOCache({
    required int usuarioId,
    int idRemoto = 10,
    EstadoSync estadoDaDespesa = EstadoSync.sincronizado,
  }) async {
    final grupoLocal = await db
        .into(db.grupos)
        .insert(
          GruposCompanion.insert(
            idRemoto: Value(idRemoto),
            usuarioId: usuarioId,
            nomeGrupo: "Viagem",
            estadoSync: EstadoSync.sincronizado,
          ),
        );

    await db
        .into(db.participantes)
        .insert(ParticipantesCompanion.insert(grupoLocal: grupoLocal, usuarioId: usuarioId, nome: "Gabriel"));

    final despesaLocal = await db
        .into(db.despesas)
        .insert(
          DespesasCompanion.insert(
            grupoLocal: grupoLocal,
            descricao: "Gasolina",
            valor: 80,
            data: DateTime(2026, 9, 20),
            pagoPorId: usuarioId,
            pagoPorNome: "Gabriel",
            estadoSync: estadoDaDespesa,
          ),
        );

    await db
        .into(db.despesaParticipantes)
        .insert(DespesaParticipantesCompanion.insert(idDespesaLocal: despesaLocal, usuarioId: usuarioId));

    await db
        .into(db.pagamentos)
        .insert(
          PagamentosCompanion.insert(
            grupoLocal: grupoLocal,
            valor: 40,
            data: DateTime(2026, 9, 20),
            pagadorId: _bruna,
            pagadorNome: "Bruna",
            recebedorId: _gabriel,
            recebedorNome: "Gabriel",
            estadoSync: EstadoSync.sincronizado,
          ),
        );

    await db
        .into(db.lembretes)
        .insert(LembretesCompanion.insert(grupoLocal: grupoLocal, devedorId: _bruna, enviadoEm: DateTime(2026, 9, 20)));

    return grupoLocal;
  }

  Future<void> esperarCacheVazio() async {
    expect(await db.select(db.grupos).get(), isEmpty);
    expect(await db.select(db.participantes).get(), isEmpty);
    expect(await db.select(db.despesas).get(), isEmpty);
    expect(await db.select(db.despesaParticipantes).get(), isEmpty);
    expect(await db.select(db.pagamentos).get(), isEmpty);
    expect(await db.select(db.lembretes).get(), isEmpty);
  }

  test("apagar o cache de uma conta esvazia as seis tabelas", () async {
    await encherOCache(usuarioId: _gabriel);

    await repository.apagarCacheDoUsuario(_gabriel);

    await esperarCacheVazio();
  });

  test("o que está pendente também sai: é do usuário que saiu", () async {
    await encherOCache(usuarioId: _gabriel, estadoDaDespesa: EstadoSync.criacaoPendente);

    await repository.apagarCacheDoUsuario(_gabriel);

    await esperarCacheVazio();
  });

  test("o cache da outra conta fica intacto", () async {
    await encherOCache(usuarioId: _gabriel);
    final daBruna = await encherOCache(usuarioId: _bruna, idRemoto: 20);

    await repository.apagarCacheDoUsuario(_gabriel);

    expect((await db.select(db.grupos).get()).map((g) => g.idLocal), [daBruna]);
    expect(await db.select(db.participantes).get(), hasLength(1));
    expect(await db.select(db.despesas).get(), hasLength(1));
    expect(await db.select(db.despesaParticipantes).get(), hasLength(1));
    expect(await db.select(db.pagamentos).get(), hasLength(1));
  });

  test("apagar o cache de quem não tem nada não quebra", () async {
    await repository.apagarCacheDoUsuario(_bruna);

    await esperarCacheVazio();
  });

  test("a fila conta só o que é do usuário", () async {
    await encherOCache(usuarioId: _gabriel, estadoDaDespesa: EstadoSync.criacaoPendente);
    await encherOCache(usuarioId: _bruna, idRemoto: 20, estadoDaDespesa: EstadoSync.criacaoPendente);

    expect(await repository.observarPendentes(_gabriel).first, 1);
    expect(await repository.observarPendentes(_bruna).first, 1);
  });

  test("acerto esperando decisão não conta na cópia da outra conta", () async {
    // Nos dois grupos o Gabriel é o recebedor, mas um deles é o cache da Bruna.
    await encherOCache(usuarioId: _gabriel);
    await encherOCache(usuarioId: _bruna, idRemoto: 20);
    await db.update(db.pagamentos).write(const PagamentosCompanion(idRemoto: Value(200)));

    expect(await repository.observarAguardandoMinhaConfirmacao(_gabriel).first, 1);
  });
}
