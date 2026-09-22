import "package:drift/drift.dart";

import "package:allypay_app/database/app_database.dart";
import "package:allypay_app/model/pagamento/status_pagamento.dart";
import "package:allypay_app/model/sync/estado_sync.dart";

/// O que atravessa as tabelas do cache: quanta coisa ainda não subiu e a
/// limpeza geral.
class SincronizacaoRepository {
  const SincronizacaoRepository(this._db);

  final AppDatabase _db;

  /// Stream, não consulta: o drift avisa a tela sempre que qualquer uma das
  /// três tabelas muda, então o contador se corrige sozinho quando algo é
  /// lançado offline ou consegue subir.
  /// Conta só a fila **deste** usuário: o aparelho pode guardar o cache de mais
  /// de uma conta, e o que é do outro não é problema de quem está logado.
  Stream<int> observarPendentes(int usuarioId) {
    return _db
        .customSelect(
          "SELECT "
          "(SELECT COUNT(*) FROM grupos WHERE usuario_id = ?2 AND estado_sync != ?1) + "
          "(SELECT COUNT(*) FROM despesas d JOIN grupos g ON g.id_local = d.grupo_local "
          "  WHERE g.usuario_id = ?2 AND d.estado_sync != ?1) + "
          "(SELECT COUNT(*) FROM pagamentos p JOIN grupos g ON g.id_local = p.grupo_local "
          "  WHERE g.usuario_id = ?2 AND p.estado_sync != ?1) "
          "AS total",
          variables: [Variable<String>(EstadoSync.sincronizado.name), Variable<int>(usuarioId)],
          readsFrom: {_db.grupos, _db.despesas, _db.pagamentos},
        )
        .watchSingle()
        .map((linha) => linha.read<int>("total"));
  }

  /// Quantos acertos esperam a decisão **deste** usuário, somando os grupos.
  /// Só conta o que já subiu (`id_remoto` não nulo) — não dá para confirmar um
  /// acerto que o servidor ainda não conhece.
  Stream<int> observarAguardandoMinhaConfirmacao(int usuarioId) {
    return _db
        .customSelect(
          "SELECT COUNT(*) AS total FROM pagamentos p "
          "JOIN grupos g ON g.id_local = p.grupo_local "
          "WHERE g.usuario_id = ?1 AND p.recebedor_id = ?1 "
          "AND p.status = ?2 AND p.id_remoto IS NOT NULL",
          variables: [Variable<int>(usuarioId), Variable<String>(StatusPagamento.aguardandoConfirmacao.name)],
          readsFrom: {_db.grupos, _db.pagamentos},
        )
        .watchSingle()
        .map((linha) => linha.read<int>("total"));
  }

  /// Apaga o cache de uma conta só, com tudo que pendurava nele. O que é de
  /// outra conta do mesmo aparelho fica onde está.
  Future<void> apagarCacheDoUsuario(int usuarioId) {
    return _db.transaction(() async {
      final grupos = await (_db.select(_db.grupos)..where((g) => g.usuarioId.equals(usuarioId))).get();
      if (grupos.isEmpty) {
        return;
      }

      final ids = [for (final grupo in grupos) grupo.idLocal];
      // Despesa e acerto não têm chave estrangeira para o grupo, então saem na
      // mão; quem divide e participantes saem pela cascade.
      await (_db.delete(_db.despesas)..where((d) => d.grupoLocal.isIn(ids))).go();
      await (_db.delete(_db.pagamentos)..where((p) => p.grupoLocal.isIn(ids))).go();
      await (_db.delete(_db.grupos)..where((g) => g.idLocal.isIn(ids))).go();
    });
  }
}
