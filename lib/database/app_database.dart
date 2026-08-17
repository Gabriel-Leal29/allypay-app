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
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) async {
      // O SQLite ignora chave estrangeira se ninguém ligar isso na conexão.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
