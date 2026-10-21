import "package:drift/drift.dart";
import "package:drift_flutter/drift_flutter.dart";

import "package:allypay_app/database/tables/despesa_participantes_table.dart";
import "package:allypay_app/database/tables/despesas_table.dart";
import "package:allypay_app/database/tables/grupos_table.dart";
import "package:allypay_app/database/tables/lembretes_table.dart";
import "package:allypay_app/database/tables/pagamentos_table.dart";
import "package:allypay_app/database/tables/participantes_table.dart";
import "package:allypay_app/model/pagamento/status_pagamento.dart";
import "package:allypay_app/model/sync/estado_sync.dart";

part "app_database.g.dart";

@DriftDatabase(tables: [Grupos, Participantes, Despesas, DespesaParticipantes, Pagamentos, Lembretes])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: "allypay"));

  // Em memória: não encosta no arquivo do aparelho.
  AppDatabase.paraTeste(super.executor);

  @override
  int get schemaVersion => 8;

  /// O drift exige um valor para coluna nova obrigatória ao recriar a tabela.
  /// Nenhuma linha sobrevive à v7 para receber isto, mas ele pede mesmo assim —
  /// e id 0 não é de ninguém.
  Map<GeneratedColumn<Object>, Expression<Object>> get _semDono => {grupos.usuarioId: const Constant(0)};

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
    // v7: o cache passou a ter dono. `usuario_id` em `grupos` diz de quem é a
    // linha, e o `id_remoto` vira único por dono (grupo) ou por grupo (despesa
    // e acerto): o mesmo registro do servidor cabe uma vez para cada conta que
    // usa o aparelho.
    // v8: `lembretes` guarda quando cada devedor foi lembrado. Nasce vazia — o
    // limite de verdade é do servidor, isto só apaga o sininho na tela.
    onUpgrade: (m, de, para) async {
      if (de < 2) {
        // O `alterTable` recria a tabela pela definição de hoje, que já tem o
        // `usuario_id` da v7: por isso ele entra como coluna nova aqui também.
        await m.alterTable(TableMigration(grupos, newColumns: [grupos.usuarioId], columnTransformer: _semDono));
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
      if (de < 7) {
        // O que está gravado é de antes de o cache ter dono, e não dá para
        // adivinhar de quem é. Como o app ainda não foi publicado, o banco
        // recomeça vazio: o primeiro login baixa tudo de novo.
        await customStatement("DELETE FROM despesa_participantes");
        await customStatement("DELETE FROM despesas");
        await customStatement("DELETE FROM pagamentos");
        await customStatement("DELETE FROM participantes");
        await customStatement("DELETE FROM grupos");

        // Recria as três: `usuario_id` entra em `grupos` e o `id_remoto` deixa
        // de ser único sozinho. O `alterTable` desliga a chave estrangeira
        // durante a troca, então nada some por cascade no caminho.
        await m.alterTable(TableMigration(grupos, newColumns: [grupos.usuarioId], columnTransformer: _semDono));
        await m.alterTable(TableMigration(despesas));
        await m.alterTable(TableMigration(pagamentos));
      }
      if (de < 8) {
        await m.createTable(lembretes);
      }
    },
    beforeOpen: (details) async {
      // O SQLite ignora chave estrangeira se ninguém ligar isso na conexão.
      await customStatement("PRAGMA foreign_keys = ON");
    },
  );
}
