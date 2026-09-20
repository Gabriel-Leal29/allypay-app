import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'package:allypay_app/database/tables/despesa_participantes_table.dart';
import 'package:allypay_app/database/tables/despesas_table.dart';
import 'package:allypay_app/database/tables/grupos_table.dart';
import 'package:allypay_app/database/tables/pagamentos_table.dart';
import 'package:allypay_app/database/tables/participantes_table.dart';
import 'package:allypay_app/model/pagamento/status_pagamento.dart';
import 'package:allypay_app/model/sync/estado_sync.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Grupos, Participantes, Despesas, DespesaParticipantes, Pagamentos])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'allypay'));

  // Em memória: não encosta no arquivo do aparelho.
  AppDatabase.paraTeste(super.executor);

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    // v2: a coluna `ultimo_erro` saiu das três tabelas — o motivo da falha é
    // recomputado ao tocar em "enviar agora". Sem `columnTransformer`, o drift
    // recria a tabela pela definição atual e copia as colunas que sobraram.
    // v3: `status` entrou em `pagamentos`; o default no SQL preenche as linhas
    // que já existiam, e o primeiro sync traz o valor do servidor por cima.
    // v4: `foto_url` entrou em `participantes`; nasce nula (= avatar de
    // inicial) e o primeiro sync do grupo preenche.
    // v5: `despesa_participantes` guarda quem divide cada despesa; nasce vazia
    // e o primeiro sync do grupo preenche.
    // v6: `ativo` entrou em `participantes`; o default `true` no SQL cobre quem
    // já estava gravado, e o sync corrige quem foi excluído.
    onUpgrade: (m, de, para) async {
      if (de < 2) {
        await m.alterTable(TableMigration(grupos));
        await m.alterTable(TableMigration(despesas));
        await m.alterTable(TableMigration(pagamentos));
      }
      if (de < 3) {
        await m.addColumn(pagamentos, pagamentos.status);
      }
      if (de < 4) {
        await m.addColumn(participantes, participantes.fotoUrl);
      }
      if (de < 5) {
        await m.createTable(despesaParticipantes);
      }
      if (de < 6) {
        await m.addColumn(participantes, participantes.ativo);
      }
    },
    beforeOpen: (details) async {
      // O SQLite ignora chave estrangeira se ninguém ligar isso na conexão.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
