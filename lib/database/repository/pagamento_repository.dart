import "package:drift/drift.dart";

import "package:allypay_app/database/app_database.dart";
import "package:allypay_app/model/auth/usuario_resumo.dart";
import "package:allypay_app/model/pagamento/pagamento.dart";
import "package:allypay_app/model/pagamento/status_pagamento.dart";
import "package:allypay_app/model/sync/estado_sync.dart";

class PagamentoRepository {
  const PagamentoRepository(this._db);

  final AppDatabase _db;

  /// Exclusão pendente fica de fora: para o usuário ela já sumiu.
  Future<List<Pagamento>> buscarPagamentosDoGrupo(int grupoLocal) async {
    final grupo = await _grupo(grupoLocal);
    if (grupo == null) {
      return const [];
    }

    final linhas =
        await (_db.select(_db.pagamentos)
              ..where(
                (p) => p.grupoLocal.equals(grupoLocal) & p.estadoSync.equalsValue(EstadoSync.exclusaoPendente).not(),
              )
              ..orderBy([(p) => OrderingTerm.desc(p.data), (p) => OrderingTerm.desc(p.idRemoto)]))
            .get();

    return [for (final linha in linhas) _paraModelo(linha, grupo.idRemoto, grupo.nomeGrupo)];
  }

  Future<List<Pagamento>> buscarPagamentosPendentesDoGrupo(int grupoLocal) async {
    final grupo = await _grupo(grupoLocal);
    if (grupo == null) {
      return const [];
    }

    final linhas =
        await (_db.select(_db.pagamentos)
              ..where((p) => p.grupoLocal.equals(grupoLocal) & p.estadoSync.equalsValue(EstadoSync.sincronizado).not())
              ..orderBy([(p) => OrderingTerm.asc(p.idLocal)]))
            .get();

    return [for (final linha in linhas) _paraModelo(linha, grupo.idRemoto, grupo.nomeGrupo)];
  }

  Future<Pagamento?> buscarPagamentoPorIdLocal(int idLocal) async {
    final linha = await _linha(idLocal);
    if (linha == null) {
      return null;
    }
    final grupo = await _grupo(linha.grupoLocal);
    return _paraModelo(linha, grupo?.idRemoto, grupo?.nomeGrupo ?? "");
  }

  Future<Set<int>> buscarIdsRemotosDosPagamentos(int grupoLocal) async {
    final linhas = await (_db.select(
      _db.pagamentos,
    )..where((p) => p.grupoLocal.equals(grupoLocal) & p.idRemoto.isNotNull())).get();
    return {for (final linha in linhas) linha.idRemoto!};
  }

  Future<Pagamento> salvarCriacaoDoPagamento({
    required int grupoLocal,
    required UsuarioResumo pagador,
    required UsuarioResumo recebedor,
    required double valor,
    required DateTime data,
    required String chaveIdempotencia,
  }) async {
    final idLocal = await _db
        .into(_db.pagamentos)
        .insert(
          PagamentosCompanion.insert(
            grupoLocal: grupoLocal,
            valor: valor,
            data: data,
            pagadorId: pagador.id,
            pagadorNome: pagador.nome,
            recebedorId: recebedor.id,
            recebedorNome: recebedor.nome,
            estadoSync: EstadoSync.criacaoPendente,
            chaveIdempotencia: Value(chaveIdempotencia),
          ),
        );

    final grupo = await _grupo(grupoLocal);
    return Pagamento(
      idLocal: idLocal,
      valor: valor,
      data: data,
      grupoId: grupo?.idRemoto,
      grupoLocal: grupoLocal,
      grupoNome: grupo?.nomeGrupo ?? "",
      pagador: pagador,
      recebedor: recebedor,
      estadoSync: EstadoSync.criacaoPendente,
      chaveIdempotencia: chaveIdempotencia,
    );
  }

  Future<Pagamento> marcarPagamentoParaExclusao(Pagamento pagamento) async {
    await (_db.update(_db.pagamentos)..where((p) => p.idLocal.equals(pagamento.idLocal!))).write(
      const PagamentosCompanion(estadoSync: Value(EstadoSync.exclusaoPendente)),
    );
    return pagamento.copyWith(estadoSync: EstadoSync.exclusaoPendente);
  }

  Future<Pagamento> marcarPagamentoSincronizado(Pagamento local, Pagamento daApi) async {
    await (_db.update(_db.pagamentos)..where((p) => p.idLocal.equals(local.idLocal!))).write(
      PagamentosCompanion(
        idRemoto: Value(daApi.id),
        valor: Value(daApi.valor),
        data: Value(daApi.data),
        status: Value(daApi.status),
        estadoSync: const Value(EstadoSync.sincronizado),
      ),
    );

    return local.copyWith(
      id: daApi.id,
      valor: daApi.valor,
      data: daApi.data,
      status: daApi.status,
      estadoSync: EstadoSync.sincronizado,
    );
  }

  Future<Pagamento> salvarDecisaoDoPagamento(Pagamento pagamento, {required bool confirmou}) async {
    final status = confirmou ? StatusPagamento.confirmado : StatusPagamento.rejeitado;
    final estado = confirmou ? EstadoSync.confirmacaoPendente : EstadoSync.rejeicaoPendente;

    await (_db.update(_db.pagamentos)..where((p) => p.idLocal.equals(pagamento.idLocal!))).write(
      PagamentosCompanion(status: Value(status), estadoSync: Value(estado)),
    );
    return pagamento.copyWith(status: status, estadoSync: estado);
  }

  Future<Pagamento> salvarStatusDoPagamento(Pagamento pagamento, StatusPagamento status) async {
    await (_db.update(_db.pagamentos)..where((p) => p.idLocal.equals(pagamento.idLocal!))).write(
      PagamentosCompanion(status: Value(status), estadoSync: const Value(EstadoSync.sincronizado)),
    );
    return pagamento.copyWith(status: status, estadoSync: EstadoSync.sincronizado);
  }

  /// O usuário aparece nos dois lados do acerto: quem pagou e quem recebeu.
  Future<void> salvarNomeDoUsuarioNosPagamentos(int usuarioId, String nome) async {
    await (_db.update(
      _db.pagamentos,
    )..where((p) => p.pagadorId.equals(usuarioId))).write(PagamentosCompanion(pagadorNome: Value(nome)));

    await (_db.update(
      _db.pagamentos,
    )..where((p) => p.recebedorId.equals(usuarioId))).write(PagamentosCompanion(recebedorNome: Value(nome)));
  }

  Future<void> apagarPagamento(int idLocal) {
    return (_db.delete(_db.pagamentos)..where((p) => p.idLocal.equals(idLocal))).go();
  }

  /// Só grava: uma página sozinha não diz o que foi apagado no servidor.
  Future<void> salvarPagamentosDaApi(int grupoLocal, List<Pagamento> pagamentos) async {
    if (await _grupo(grupoLocal) == null) {
      return;
    }

    await _db.transaction(() async {
      for (final pagamento in pagamentos) {
        await _upsert(grupoLocal, pagamento);
      }
    });
  }

  /// Linha suja fica: ela ainda tem o que mandar ao servidor.
  Future<void> apagarPagamentosSumidos(int grupoLocal, Set<int> idsRemotos) async {
    if (idsRemotos.isEmpty) {
      return;
    }

    await (_db.delete(_db.pagamentos)..where(
          (p) =>
              p.grupoLocal.equals(grupoLocal) &
              p.idRemoto.isIn(idsRemotos) &
              p.estadoSync.equalsValue(EstadoSync.sincronizado),
        ))
        .go();
  }

  Future<void> _upsert(int grupoLocal, Pagamento pagamento) async {
    // Dentro do grupo, não no banco inteiro: o mesmo acerto do servidor existe
    // uma vez em cada cópia local do grupo, uma por conta do aparelho.
    final existente = await (_db.select(
      _db.pagamentos,
    )..where((p) => p.grupoLocal.equals(grupoLocal) & p.idRemoto.equals(pagamento.id!))).getSingleOrNull();

    // Linha suja não é tocada: o que o usuário registrou offline sobe depois e
    // é ele que deve prevalecer.
    if (existente != null && existente.estadoSync.pendente) {
      return;
    }

    if (existente == null) {
      await _db
          .into(_db.pagamentos)
          .insert(
            PagamentosCompanion.insert(
              idRemoto: Value(pagamento.id),
              grupoLocal: grupoLocal,
              valor: pagamento.valor,
              data: pagamento.data,
              pagadorId: pagamento.pagador.id,
              pagadorNome: pagamento.pagador.nome,
              recebedorId: pagamento.recebedor.id,
              recebedorNome: pagamento.recebedor.nome,
              status: Value(pagamento.status),
              estadoSync: EstadoSync.sincronizado,
            ),
          );
      return;
    }

    await (_db.update(_db.pagamentos)..where((p) => p.idLocal.equals(existente.idLocal))).write(
      PagamentosCompanion(
        valor: Value(pagamento.valor),
        data: Value(pagamento.data),
        pagadorId: Value(pagamento.pagador.id),
        pagadorNome: Value(pagamento.pagador.nome),
        recebedorId: Value(pagamento.recebedor.id),
        recebedorNome: Value(pagamento.recebedor.nome),
        status: Value(pagamento.status),
        estadoSync: const Value(EstadoSync.sincronizado),
      ),
    );
  }

  Future<PagamentoLinha?> _linha(int idLocal) {
    return (_db.select(_db.pagamentos)..where((p) => p.idLocal.equals(idLocal))).getSingleOrNull();
  }

  Future<GrupoLinha?> _grupo(int idLocal) {
    return (_db.select(_db.grupos)..where((g) => g.idLocal.equals(idLocal))).getSingleOrNull();
  }

  Pagamento _paraModelo(PagamentoLinha linha, int? grupoRemoto, String grupoNome) {
    return Pagamento(
      id: linha.idRemoto,
      idLocal: linha.idLocal,
      valor: linha.valor,
      data: linha.data,
      grupoId: grupoRemoto,
      grupoLocal: linha.grupoLocal,
      grupoNome: grupoNome,
      pagador: UsuarioResumo(id: linha.pagadorId, nome: linha.pagadorNome),
      recebedor: UsuarioResumo(id: linha.recebedorId, nome: linha.recebedorNome),
      status: linha.status,
      estadoSync: linha.estadoSync,
      chaveIdempotencia: linha.chaveIdempotencia,
    );
  }
}
