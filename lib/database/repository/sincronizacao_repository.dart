import 'package:drift/drift.dart';

import 'package:allypay_app/database/app_database.dart';
import 'package:allypay_app/model/sync/estado_sync.dart';

/// Quanta coisa ainda não subiu, somando grupos, despesas e acertos.
class SincronizacaoRepository {
  const SincronizacaoRepository(this._db);

  final AppDatabase _db;

  /// Stream, não consulta: o drift avisa a tela sempre que qualquer uma das
  /// três tabelas muda, então o contador se corrige sozinho quando algo é
  /// lançado offline ou consegue subir.
  Stream<int> observarPendentes() {
    const sincronizado = 'sincronizado';
    return _db
        .customSelect(
          'SELECT '
          '(SELECT COUNT(*) FROM grupos WHERE estado_sync != ?1) + '
          '(SELECT COUNT(*) FROM despesas WHERE estado_sync != ?1) + '
          '(SELECT COUNT(*) FROM pagamentos WHERE estado_sync != ?1) '
          'AS total',
          variables: [Variable<String>(sincronizado)],
          readsFrom: {_db.grupos, _db.despesas, _db.pagamentos},
        )
        .watchSingle()
        .map((linha) => linha.read<int>('total'));
  }

  Future<int> contarPendentes() async {
    final grupos = await _contar(_db.grupos.estadoSync.name, 'grupos');
    final despesas = await _contar(_db.despesas.estadoSync.name, 'despesas');
    final pagamentos = await _contar(
      _db.pagamentos.estadoSync.name,
      'pagamentos',
    );
    return grupos + despesas + pagamentos;
  }

  Future<int> _contar(String coluna, String tabela) async {
    final linha = await _db
        .customSelect(
          'SELECT COUNT(*) AS total FROM $tabela WHERE $coluna != ?1',
          variables: [Variable<String>(EstadoSync.sincronizado.name)],
        )
        .getSingle();
    return linha.read<int>('total');
  }
}
