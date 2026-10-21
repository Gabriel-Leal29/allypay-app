import "package:drift/drift.dart" show Value;
import "package:drift/native.dart";
import "package:flutter_test/flutter_test.dart";

import "package:allypay_app/database/app_database.dart";
import "package:allypay_app/model/sync/estado_sync.dart";

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.paraTeste(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<int> inserirGrupo({int? idRemoto, int usuarioId = 7, EstadoSync estado = EstadoSync.sincronizado}) {
    return db
        .into(db.grupos)
        .insert(
          GruposCompanion.insert(
            idRemoto: Value(idRemoto),
            usuarioId: usuarioId,
            nomeGrupo: "Viagem",
            estadoSync: estado,
          ),
        );
  }

  Future<int> inserirDespesa(int grupoLocal, {int? idRemoto}) {
    return db
        .into(db.despesas)
        .insert(
          DespesasCompanion.insert(
            idRemoto: Value(idRemoto),
            grupoLocal: grupoLocal,
            descricao: "Mercado",
            valor: 90,
            data: DateTime(2026, 9, 12),
            pagoPorId: 7,
            pagoPorNome: "Gabriel",
            estadoSync: EstadoSync.sincronizado,
          ),
        );
  }

  test("abre no schema v8 com as seis tabelas vazias", () async {
    expect(db.schemaVersion, 8);

    expect(await db.select(db.grupos).get(), isEmpty);
    expect(await db.select(db.participantes).get(), isEmpty);
    expect(await db.select(db.despesas).get(), isEmpty);
    expect(await db.select(db.despesaParticipantes).get(), isEmpty);
    expect(await db.select(db.pagamentos).get(), isEmpty);
    expect(await db.select(db.lembretes).get(), isEmpty);
  });

  test("participante some junto com o grupo (cascade ligado)", () async {
    final grupoLocal = await inserirGrupo(idRemoto: 10);
    await db
        .into(db.participantes)
        .insert(ParticipantesCompanion.insert(grupoLocal: grupoLocal, usuarioId: 7, nome: "Gabriel"));

    await (db.delete(db.grupos)..where((g) => g.idLocal.equals(grupoLocal))).go();

    expect(await db.select(db.participantes).get(), isEmpty);
  });

  test("quem divide some junto com a despesa (cascade ligado)", () async {
    final grupoLocal = await inserirGrupo(idRemoto: 10);
    final despesaLocal = await db
        .into(db.despesas)
        .insert(
          DespesasCompanion.insert(
            grupoLocal: grupoLocal,
            descricao: "Mercado",
            valor: 90,
            data: DateTime(2026, 9, 12),
            pagoPorId: 7,
            pagoPorNome: "Gabriel",
            estadoSync: EstadoSync.sincronizado,
          ),
        );
    await db.batch((batch) {
      batch.insertAll(db.despesaParticipantes, [
        DespesaParticipantesCompanion.insert(idDespesaLocal: despesaLocal, usuarioId: 7),
        DespesaParticipantesCompanion.insert(idDespesaLocal: despesaLocal, usuarioId: 8),
      ]);
    });

    await (db.delete(db.despesas)..where((d) => d.idLocal.equals(despesaLocal))).go();

    expect(await db.select(db.despesaParticipantes).get(), isEmpty);
  });

  test("dois grupos pendentes convivem sem idRemoto", () async {
    await inserirGrupo(estado: EstadoSync.criacaoPendente);
    await inserirGrupo(estado: EstadoSync.criacaoPendente);

    final pendentes = await (db.select(db.grupos)..where((g) => g.idRemoto.isNull())).get();

    expect(pendentes, hasLength(2));
    expect(pendentes.every((g) => g.estadoSync.pendente), isTrue);
  });

  test("despesa nasce presa ao grupo local, mesmo sem id remoto", () async {
    final grupoLocal = await inserirGrupo(estado: EstadoSync.criacaoPendente);

    await db
        .into(db.despesas)
        .insert(
          DespesasCompanion.insert(
            grupoLocal: grupoLocal,
            descricao: "Gasolina",
            valor: 120.50,
            data: DateTime(2026, 8, 2),
            pagoPorId: 7,
            pagoPorNome: "Gabriel",
            estadoSync: EstadoSync.criacaoPendente,
          ),
        );

    final despesa = await db.select(db.despesas).getSingle();

    expect(despesa.idRemoto, isNull);
    expect(despesa.grupoLocal, grupoLocal);
    expect(despesa.estadoSync, EstadoSync.criacaoPendente);
  });

  group("cache com dono (v7)", () {
    test("o mesmo grupo do servidor cabe uma vez para cada usuário", () async {
      await inserirGrupo(idRemoto: 10, usuarioId: 7);
      await inserirGrupo(idRemoto: 10, usuarioId: 8);

      final linhas = await db.select(db.grupos).get();
      expect(linhas, hasLength(2));
      expect(linhas.map((g) => g.usuarioId), [7, 8]);
    });

    test("mas não duas vezes para o mesmo usuário", () async {
      await inserirGrupo(idRemoto: 10, usuarioId: 7);

      await expectLater(inserirGrupo(idRemoto: 10, usuarioId: 7), throwsA(anything));
    });

    test("a mesma despesa do servidor cabe em cada cópia do grupo", () async {
      final doGabriel = await inserirGrupo(idRemoto: 10, usuarioId: 7);
      final daBruna = await inserirGrupo(idRemoto: 10, usuarioId: 8);

      await inserirDespesa(doGabriel, idRemoto: 100);
      await inserirDespesa(daBruna, idRemoto: 100);

      expect(await db.select(db.despesas).get(), hasLength(2));
    });

    test("mas não duas vezes no mesmo grupo", () async {
      final grupoLocal = await inserirGrupo(idRemoto: 10, usuarioId: 7);
      await inserirDespesa(grupoLocal, idRemoto: 100);

      await expectLater(inserirDespesa(grupoLocal, idRemoto: 100), throwsA(anything));
    });
  });
}
