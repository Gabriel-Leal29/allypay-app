import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'package:allypay_app/database/tables/despesas_table.dart';
import 'package:allypay_app/database/tables/grupos_table.dart';
import 'package:allypay_app/database/tables/pagamentos_table.dart';
import 'package:allypay_app/database/tables/participantes_table.dart';
import 'package:allypay_app/model/sync/estado_sync.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [Grupos, Participantes, Despesas, Pagamentos],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'allypay'));

  // Banco em memória, para teste — não encosta no arquivo do aparelho.
  AppDatabase.paraTeste(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    // v2: a coluna `ultimo_erro` saiu das três tabelas. O motivo de uma falha
    // é recomputado ao tocar em "enviar agora" — guardar não servia a ninguém.
    // Sem `columnTransformer`, o drift recria a tabela pela definição atual e
    // copia as colunas que sobraram.
    onUpgrade: (m, de, para) async {
      if (de < 2) {
        await m.alterTable(TableMigration(grupos));
        await m.alterTable(TableMigration(despesas));
        await m.alterTable(TableMigration(pagamentos));
      }
    },
    beforeOpen: (details) async {
      // O SQLite ignora chave estrangeira se ninguém ligar isso na conexão.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
