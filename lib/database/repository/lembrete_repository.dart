import "package:allypay_app/database/app_database.dart";

/// Quando cada devedor foi lembrado, só no aparelho. Quem manda no limite é o
/// servidor; isto existe para o sininho já nascer apagado, sem perguntar.
class LembreteRepository {
  const LembreteRepository(this._db);

  final AppDatabase _db;

  /// O grupo inteiro de uma vez: a aba Resumo desenha todos os saldos juntos.
  Future<Map<int, DateTime>> buscarLembretesDoGrupo(int grupoLocal) async {
    final linhas = await (_db.select(_db.lembretes)..where((l) => l.grupoLocal.equals(grupoLocal))).get();
    return {for (final linha in linhas) linha.devedorId: linha.enviadoEm};
  }

  Future<void> salvarEnvioDoLembrete(int grupoLocal, int devedorId, DateTime enviadoEm) {
    return _db
        .into(_db.lembretes)
        .insertOnConflictUpdate(
          LembretesCompanion.insert(grupoLocal: grupoLocal, devedorId: devedorId, enviadoEm: enviadoEm),
        );
  }
}
