import "package:drift/drift.dart" show Value;
import "package:drift/native.dart";
import "package:flutter_test/flutter_test.dart";

import "package:allypay_app/database/app_database.dart";
import "package:allypay_app/database/repository/lembrete_repository.dart";
import "package:allypay_app/model/sync/estado_sync.dart";

const _gabriel = 7;
const _bruna = 8;
const _andre = 9;

void main() {
  late AppDatabase db;
  late LembreteRepository repository;

  setUp(() {
    db = AppDatabase.paraTeste(NativeDatabase.memory());
    repository = LembreteRepository(db);
  });
  tearDown(() => db.close());

  Future<int> inserirGrupo({int idRemoto = 10, int usuarioId = _gabriel}) {
    return db
        .into(db.grupos)
        .insert(
          GruposCompanion.insert(
            idRemoto: Value(idRemoto),
            usuarioId: usuarioId,
            nomeGrupo: "Viagem",
            estadoSync: EstadoSync.sincronizado,
          ),
        );
  }

  test("grupo sem lembrete nenhum devolve mapa vazio", () async {
    final grupoLocal = await inserirGrupo();

    expect(await repository.buscarLembretesDoGrupo(grupoLocal), isEmpty);
  });

  test("guarda a data por devedor", () async {
    final grupoLocal = await inserirGrupo();
    final ontem = DateTime(2026, 10, 19, 9);
    final hoje = DateTime(2026, 10, 20, 8, 30);

    await repository.salvarEnvioDoLembrete(grupoLocal, _bruna, ontem);
    await repository.salvarEnvioDoLembrete(grupoLocal, _andre, hoje);

    expect(await repository.buscarLembretesDoGrupo(grupoLocal), {_bruna: ontem, _andre: hoje});
  });

  test("lembrar de novo troca a data, não cria outra linha", () async {
    final grupoLocal = await inserirGrupo();
    await repository.salvarEnvioDoLembrete(grupoLocal, _bruna, DateTime(2026, 10, 19, 9));

    final agora = DateTime(2026, 10, 20, 8, 30);
    await repository.salvarEnvioDoLembrete(grupoLocal, _bruna, agora);

    expect(await db.select(db.lembretes).get(), hasLength(1));
    expect(await repository.buscarLembretesDoGrupo(grupoLocal), {_bruna: agora});
  });

  test("o lembrete de um grupo não aparece no outro", () async {
    final viagem = await inserirGrupo();
    final republica = await inserirGrupo(idRemoto: 11);
    await repository.salvarEnvioDoLembrete(viagem, _bruna, DateTime(2026, 10, 20));

    expect(await repository.buscarLembretesDoGrupo(republica), isEmpty);
  });

  test("a mesma pessoa cabe uma vez em cada conta do aparelho", () async {
    final doGabriel = await inserirGrupo();
    final daBruna = await inserirGrupo(usuarioId: _bruna);

    await repository.salvarEnvioDoLembrete(doGabriel, _andre, DateTime(2026, 10, 20));
    await repository.salvarEnvioDoLembrete(daBruna, _andre, DateTime(2026, 10, 18));

    // Cópias separadas do mesmo grupo do servidor: lembrar pela conta de um não
    // apaga o sininho da conta do outro.
    expect((await repository.buscarLembretesDoGrupo(doGabriel))[_andre], DateTime(2026, 10, 20));
    expect((await repository.buscarLembretesDoGrupo(daBruna))[_andre], DateTime(2026, 10, 18));
  });

  test("apagar o grupo leva os lembretes junto", () async {
    final grupoLocal = await inserirGrupo();
    await repository.salvarEnvioDoLembrete(grupoLocal, _bruna, DateTime(2026, 10, 20));

    await (db.delete(db.grupos)..where((g) => g.idLocal.equals(grupoLocal))).go();

    expect(await db.select(db.lembretes).get(), isEmpty);
  });
}
