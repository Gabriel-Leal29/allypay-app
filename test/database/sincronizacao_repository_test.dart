import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:allypay_app/database/app_database.dart';
import 'package:allypay_app/database/repository/sincronizacao_repository.dart';
import 'package:allypay_app/model/sync/estado_sync.dart';

void main() {
  late AppDatabase db;
  late SincronizacaoRepository repository;

  setUp(() {
    db = AppDatabase.paraTeste(NativeDatabase.memory());
    repository = SincronizacaoRepository(db);
  });
  tearDown(() => db.close());

  /// Um grupo com participante, despesa (com quem divide) e acerto dentro.
  Future<void> encherOCache({required EstadoSync estadoDaDespesa}) async {
    final grupoLocal = await db
        .into(db.grupos)
        .insert(
          GruposCompanion.insert(idRemoto: const Value(10), nomeGrupo: 'Viagem', estadoSync: EstadoSync.sincronizado),
        );

    await db
        .into(db.participantes)
        .insert(ParticipantesCompanion.insert(grupoLocal: grupoLocal, usuarioId: 7, nome: 'Gabriel'));

    final despesaLocal = await db
        .into(db.despesas)
        .insert(
          DespesasCompanion.insert(
            grupoLocal: grupoLocal,
            descricao: 'Gasolina',
            valor: 80,
            data: DateTime(2026, 9, 20),
            pagoPorId: 7,
            pagoPorNome: 'Gabriel',
            estadoSync: estadoDaDespesa,
          ),
        );

    await db
        .into(db.despesaParticipantes)
        .insert(DespesaParticipantesCompanion.insert(idDespesaLocal: despesaLocal, usuarioId: 7));

    await db
        .into(db.pagamentos)
        .insert(
          PagamentosCompanion.insert(
            grupoLocal: grupoLocal,
            valor: 40,
            data: DateTime(2026, 9, 20),
            pagadorId: 8,
            pagadorNome: 'Bruna',
            recebedorId: 7,
            recebedorNome: 'Gabriel',
            estadoSync: EstadoSync.sincronizado,
          ),
        );
  }

  Future<void> esperarCacheVazio() async {
    expect(await db.select(db.grupos).get(), isEmpty);
    expect(await db.select(db.participantes).get(), isEmpty);
    expect(await db.select(db.despesas).get(), isEmpty);
    expect(await db.select(db.despesaParticipantes).get(), isEmpty);
    expect(await db.select(db.pagamentos).get(), isEmpty);
  }

  test('apagar o cache esvazia as cinco tabelas', () async {
    await encherOCache(estadoDaDespesa: EstadoSync.sincronizado);

    await repository.apagarCacheDoAparelho();

    await esperarCacheVazio();
  });

  test('o que está pendente também sai: é do usuário que saiu', () async {
    await encherOCache(estadoDaDespesa: EstadoSync.criacaoPendente);

    await repository.apagarCacheDoAparelho();

    await esperarCacheVazio();
  });

  test('apagar o cache vazio não quebra', () async {
    await repository.apagarCacheDoAparelho();

    await esperarCacheVazio();
  });
}
