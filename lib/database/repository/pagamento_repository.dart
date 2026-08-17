import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import 'package:allypay_app/core/network/api_exception.dart';
import 'package:allypay_app/core/utils/datas.dart';
import 'package:allypay_app/core/utils/identificador.dart';
import 'package:allypay_app/database/app_database.dart';
import 'package:allypay_app/model/auth/usuario_resumo.dart';
import 'package:allypay_app/model/pagamento/pagamento.dart';
import 'package:allypay_app/model/pagina.dart';
import 'package:allypay_app/model/sync/estado_sync.dart';
import 'package:allypay_app/service/pagamento_service.dart';

class PagamentoRepository {
  const PagamentoRepository(this._service, this._db);

  final PagamentoService _service;
  final AppDatabase _db;

  Future<List<Pagamento>> lerCache(int grupoLocal) async {
    final grupo = await _grupoPorIdLocal(grupoLocal);
    if (grupo == null) return const [];

    final linhas =
        await (_db.select(_db.pagamentos)
              // Estornado pelo usuário some da tela na hora, mesmo antes de o
              // DELETE sair do aparelho.
              ..where(
                (p) =>
                    p.grupoLocal.equals(grupo.idLocal) &
                    p.estadoSync
                        .equalsValue(EstadoSync.exclusaoPendente)
                        .not(),
              )
              ..orderBy([
                (p) => OrderingTerm.desc(p.data),
                (p) => OrderingTerm.desc(p.idRemoto),
              ]))
            .get();

    return [
      for (final linha in linhas)
        _paraModelo(linha, grupo.idRemoto, grupo.nomeGrupo),
    ];
  }

  /// Grupo que ainda não subiu não tem acerto no servidor para buscar.
  Future<Pagina<Pagamento>> sincronizar(int grupoLocal, {int page = 0}) async {
    final idRemoto = (await _grupoPorIdLocal(grupoLocal))?.idRemoto;
    if (idRemoto == null) return Pagina.vazia();

    final pagina = await _service.listar(idRemoto, page: page);
    await _gravar(grupoLocal, pagina.content, primeiraPagina: page == 0);
    return pagina;
  }

  /// Todas as páginas, pelo mesmo motivo das despesas: o resumo soma tudo.
  Future<void> sincronizarTudo(int grupoLocal) async {
    var pagina = 0;
    while (pagina < 50) {
      final proxima = (await sincronizar(
        grupoLocal,
        page: pagina,
      )).proximaPagina;
      if (proxima == null) return;
      pagina = proxima;
    }
  }

  /// Grava primeiro, manda depois — igual à despesa.
  Future<Pagamento> registrar(
    int grupoLocal, {
    required UsuarioResumo pagador,
    required UsuarioResumo recebedor,
    required double valor,
    DateTime? data,
  }) async {
    final grupo = await _grupoPorIdLocal(grupoLocal);
    if (grupo == null) {
      throw ApiException.inesperada(
        StateError('Grupo nao esta no cache do aparelho.'),
      );
    }

    final idLocal = await _db
        .into(_db.pagamentos)
        .insert(
          PagamentosCompanion.insert(
            grupoLocal: grupo.idLocal,
            valor: valor,
            data: data ?? DateTime.now(),
            pagadorId: pagador.id,
            pagadorNome: pagador.nome,
            recebedorId: recebedor.id,
            recebedorNome: recebedor.nome,
            estadoSync: EstadoSync.criacaoPendente,
            chaveIdempotencia: Value(Identificador.uuidV4()),
          ),
        );

    try {
      await enviarPendente(idLocal);
    } on ApiException catch (e) {
      if (!e.falhaDeRede) {
        await _apagarLinha(idLocal);
        rethrow;
      }
    }
    return (await _porIdLocal(idLocal))!;
  }

  /// Estorno: se o acerto nunca subiu, a linha morre aqui; se já existe no
  /// servidor, fica marcada até o `DELETE` confirmar.
  Future<void> excluir(int idLocal) async {
    final linha = await _porLinha(idLocal);
    if (linha == null) return;

    if (linha.idRemoto == null) {
      await _apagarLinha(idLocal);
      return;
    }

    await (_db.update(
      _db.pagamentos,
    )..where((p) => p.idLocal.equals(idLocal))).write(
      const PagamentosCompanion(estadoSync: Value(EstadoSync.exclusaoPendente)),
    );

    try {
      await enviarPendente(idLocal);
    } on ApiException catch (e) {
      if (!e.falhaDeRede) rethrow;
    }
  }

  /// Acerto não tem edição na API: só nasce e é estornado.
  Future<void> enviarPendente(int idLocal) async {
    final linha = await _porLinha(idLocal);
    if (linha == null || !linha.estadoSync.pendente) return;

    final grupoRemoto = (await _grupoPorIdLocal(linha.grupoLocal))?.idRemoto;
    if (grupoRemoto == null) return;

    try {
      switch (linha.estadoSync) {
        case EstadoSync.criacaoPendente:
        case EstadoSync.edicaoPendente:
          final registrado = await _service.registrar(
            grupoRemoto,
            recebedorId: linha.recebedorId,
            valor: linha.valor,
            data: Datas.paraEnvio(linha.data),
            chaveIdempotencia: linha.chaveIdempotencia,
          );
          await _marcarSincronizado(idLocal, registrado);

        case EstadoSync.exclusaoPendente:
          await _service.excluir(grupoRemoto, linha.idRemoto!);
          await _apagarLinha(idLocal);

        case EstadoSync.sincronizado:
          return;
      }
    } on ApiException catch (e) {
      // 404 estornando é sucesso disfarçado: já não existe do outro lado.
      if (linha.estadoSync == EstadoSync.exclusaoPendente &&
          e.tipo == TipoFalha.naoEncontrado) {
        await _apagarLinha(idLocal);
        return;
      }
      await _registrarTentativa(idLocal, e);
      rethrow;
    }
  }

  Future<void> enviarPendentes(int grupoLocal) async {
    final grupo = await _grupoPorIdLocal(grupoLocal);
    if (grupo == null) return;

    final pendentes =
        await (_db.select(_db.pagamentos)
              ..where(
                (p) =>
                    p.grupoLocal.equals(grupo.idLocal) &
                    p.estadoSync.equalsValue(EstadoSync.sincronizado).not(),
              )
              ..orderBy([(p) => OrderingTerm.asc(p.idLocal)]))
            .get();

    for (final pendente in pendentes) {
      try {
        await enviarPendente(pendente.idLocal);
      } on ApiException catch (e) {
        debugPrint('Acerto ${pendente.idLocal} não subiu: ${e.message}');
      }
    }
  }

  Future<void> _marcarSincronizado(int idLocal, Pagamento pagamento) {
    return (_db.update(
      _db.pagamentos,
    )..where((p) => p.idLocal.equals(idLocal))).write(
      PagamentosCompanion(
        idRemoto: Value(pagamento.id),
        valor: Value(pagamento.valor),
        data: Value(pagamento.data),
        estadoSync: const Value(EstadoSync.sincronizado),
        tentativas: const Value(0),
        ultimoErro: const Value(null),
      ),
    );
  }

  Future<void> _registrarTentativa(int idLocal, ApiException erro) async {
    final linha = await _porLinha(idLocal);
    if (linha == null) return;
    await (_db.update(
      _db.pagamentos,
    )..where((p) => p.idLocal.equals(idLocal))).write(
      PagamentosCompanion(
        tentativas: Value(linha.tentativas + 1),
        ultimoErro: Value(erro.message),
      ),
    );
  }

  Future<void> _apagarLinha(int idLocal) {
    return (_db.delete(
      _db.pagamentos,
    )..where((p) => p.idLocal.equals(idLocal))).go();
  }

  Future<void> _gravar(
    int grupoLocal,
    List<Pagamento> pagamentos, {
    required bool primeiraPagina,
  }) async {
    final grupo = await _grupoPorIdLocal(grupoLocal);
    if (grupo == null) return;

    await _db.transaction(() async {
      for (final pagamento in pagamentos) {
        await _upsert(grupo.idLocal, pagamento);
      }
      if (primeiraPagina) await _apagarSumidos(grupo.idLocal, pagamentos);
    });
  }

  Future<void> _upsert(int grupoLocal, Pagamento pagamento) async {
    final existente = await (_db.select(
      _db.pagamentos,
    )..where((p) => p.idRemoto.equals(pagamento.id!))).getSingleOrNull();

    // O que está pendente é trabalho do usuário: a cópia do servidor não passa
    // por cima dele.
    if (existente != null && existente.estadoSync.pendente) return;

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
              estadoSync: EstadoSync.sincronizado,
            ),
          );
      return;
    }

    await (_db.update(
      _db.pagamentos,
    )..where((p) => p.idLocal.equals(existente.idLocal))).write(
      PagamentosCompanion(
        valor: Value(pagamento.valor),
        data: Value(pagamento.data),
        pagadorId: Value(pagamento.pagador.id),
        pagadorNome: Value(pagamento.pagador.nome),
        recebedorId: Value(pagamento.recebedor.id),
        recebedorNome: Value(pagamento.recebedor.nome),
        estadoSync: const Value(EstadoSync.sincronizado),
      ),
    );
  }

  Future<void> _apagarSumidos(int grupoLocal, List<Pagamento> recebidos) {
    final ids = recebidos.map((p) => p.id!).toList();
    final apagar = _db.delete(_db.pagamentos);

    Expression<bool> doGrupoJaSincronizado($PagamentosTable p) =>
        p.grupoLocal.equals(grupoLocal) &
        p.idRemoto.isNotNull() &
        p.estadoSync.equalsValue(EstadoSync.sincronizado);

    if (ids.isEmpty) {
      apagar.where(doGrupoJaSincronizado);
    } else {
      apagar.where((p) => doGrupoJaSincronizado(p) & p.idRemoto.isNotIn(ids));
    }
    return apagar.go();
  }

  Future<PagamentoLinha?> _porLinha(int idLocal) {
    return (_db.select(
      _db.pagamentos,
    )..where((p) => p.idLocal.equals(idLocal))).getSingleOrNull();
  }

  Future<Pagamento?> _porIdLocal(int idLocal) async {
    final linha = await _porLinha(idLocal);
    if (linha == null) return null;
    final grupo = await _grupoPorIdLocal(linha.grupoLocal);
    return _paraModelo(linha, grupo?.idRemoto ?? 0, grupo?.nomeGrupo ?? '');
  }

  Future<GrupoLinha?> _grupoPorIdLocal(int idLocal) {
    return (_db.select(
      _db.grupos,
    )..where((g) => g.idLocal.equals(idLocal))).getSingleOrNull();
  }

  Pagamento _paraModelo(
    PagamentoLinha linha,
    int? grupoRemoto,
    String grupoNome,
  ) {
    return Pagamento(
      id: linha.idRemoto,
      idLocal: linha.idLocal,
      valor: linha.valor,
      data: linha.data,
      grupoId: grupoRemoto,
      grupoNome: grupoNome,
      pagador: UsuarioResumo(id: linha.pagadorId, nome: linha.pagadorNome),
      recebedor: UsuarioResumo(
        id: linha.recebedorId,
        nome: linha.recebedorNome,
      ),
      estadoSync: linha.estadoSync,
    );
  }
}
