import 'package:drift/drift.dart';

import 'package:allypay_app/database/app_database.dart';
import 'package:allypay_app/model/pagamento/status_pagamento.dart';
import 'package:allypay_app/model/sync/estado_sync.dart';

/// O que atravessa as tabelas do cache: quanta coisa ainda não subiu e a
/// limpeza geral.
class SincronizacaoRepository {
  const SincronizacaoRepository(this._db);

  final AppDatabase _db;

  /// Stream, não consulta: o drift avisa a tela sempre que qualquer uma das
  /// três tabelas muda, então o contador se corrige sozinho quando algo é
  /// lançado offline ou consegue subir.
  Stream<int> observarPendentes() {
    return _db
        .customSelect(
          'SELECT '
          '(SELECT COUNT(*) FROM grupos WHERE estado_sync != ?1) + '
          '(SELECT COUNT(*) FROM despesas WHERE estado_sync != ?1) + '
          '(SELECT COUNT(*) FROM pagamentos WHERE estado_sync != ?1) '
          'AS total',
          variables: [Variable<String>(EstadoSync.sincronizado.name)],
          readsFrom: {_db.grupos, _db.despesas, _db.pagamentos},
        )
        .watchSingle()
        .map((linha) => linha.read<int>('total'));
  }

  /// Quantos acertos esperam a decisão **deste** usuário, somando os grupos.
  /// Só conta o que já subiu (`id_remoto` não nulo) — não dá para confirmar um
  /// acerto que o servidor ainda não conhece.
  Stream<int> observarAguardandoMinhaConfirmacao(int usuarioId) {
    return _db
        .customSelect(
          'SELECT COUNT(*) AS total FROM pagamentos '
          'WHERE recebedor_id = ?1 AND status = ?2 AND id_remoto IS NOT NULL',
          variables: [Variable<int>(usuarioId), Variable<String>(StatusPagamento.aguardandoConfirmacao.name)],
          readsFrom: {_db.pagamentos},
        )
        .watchSingle()
        .map((linha) => linha.read<int>('total'));
  }

  Future<void> apagarCacheDoAparelho() {
    // apaga tudo ao deletar uma conta
    return _db.transaction(() async {
      await _db.delete(_db.despesaParticipantes).go();
      await _db.delete(_db.despesas).go();
      await _db.delete(_db.pagamentos).go();
      await _db.delete(_db.participantes).go();
      await _db.delete(_db.grupos).go();
    });
  }
}
