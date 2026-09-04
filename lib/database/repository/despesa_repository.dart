import 'package:drift/drift.dart';

import 'package:allypay_app/database/app_database.dart';
import 'package:allypay_app/model/auth/usuario_resumo.dart';
import 'package:allypay_app/model/despesa/categoria.dart';
import 'package:allypay_app/model/despesa/despesa.dart';
import 'package:allypay_app/model/sync/estado_sync.dart';

class DespesaRepository {
  const DespesaRepository(this._db);

  final AppDatabase _db;

  /// Exclusão pendente fica de fora: para o usuário ela já sumiu.
  Future<List<Despesa>> buscarDespesasDoGrupo(int grupoLocal) async {
    final grupo = await _grupo(grupoLocal);
    if (grupo == null) return const [];

    final linhas =
        await (_db.select(_db.despesas)
              ..where(
                (d) =>
                    d.grupoLocal.equals(grupoLocal) &
                    d.estadoSync.equalsValue(EstadoSync.exclusaoPendente).not(),
              )
              ..orderBy([
                (d) => OrderingTerm.desc(d.data),
                (d) => OrderingTerm.desc(d.idRemoto),
              ]))
            .get();

    return [
      for (final linha in linhas)
        _paraModelo(linha, grupo.idRemoto, grupo.nomeGrupo),
    ];
  }

  Future<List<Despesa>> buscarDespesasPendentesDoGrupo(int grupoLocal) async {
    final grupo = await _grupo(grupoLocal);
    if (grupo == null) return const [];

    final linhas =
        await (_db.select(_db.despesas)
              ..where(
                (d) =>
                    d.grupoLocal.equals(grupoLocal) &
                    d.estadoSync.equalsValue(EstadoSync.sincronizado).not(),
              )
              ..orderBy([(d) => OrderingTerm.asc(d.idLocal)]))
            .get();

    return [
      for (final linha in linhas)
        _paraModelo(linha, grupo.idRemoto, grupo.nomeGrupo),
    ];
  }

  Future<Despesa?> buscarDespesaPorIdLocal(int idLocal) async {
    final linha = await _linha(idLocal);
    if (linha == null) return null;
    final grupo = await _grupo(linha.grupoLocal);
    return _paraModelo(linha, grupo?.idRemoto, grupo?.nomeGrupo ?? '');
  }

  Future<Despesa> salvarCriacaoDaDespesa({
    required int grupoLocal,
    required UsuarioResumo autor,
    required String descricao,
    required double valor,
    required DateTime data,
    required String chaveIdempotencia,
    Categoria? categoria,
  }) async {
    final idLocal = await _db
        .into(_db.despesas)
        .insert(
          DespesasCompanion.insert(
            grupoLocal: grupoLocal,
            descricao: descricao,
            valor: valor,
            data: data,
            categoria: Value(categoria?.valorApi),
            pagoPorId: autor.id,
            pagoPorNome: autor.nome,
            estadoSync: EstadoSync.criacaoPendente,
            chaveIdempotencia: Value(chaveIdempotencia),
          ),
        );

    final grupo = await _grupo(grupoLocal);
    return Despesa(
      idLocal: idLocal,
      descricao: descricao,
      valor: valor,
      data: data,
      categoria: categoria,
      grupoId: grupo?.idRemoto,
      grupoLocal: grupoLocal,
      grupoNome: grupo?.nomeGrupo ?? '',
      pagoPor: autor,
      estadoSync: EstadoSync.criacaoPendente,
      chaveIdempotencia: chaveIdempotencia,
    );
  }

  Future<Despesa> salvarEdicaoDaDespesa(
    Despesa atual, {
    required String descricao,
    required double valor,
    required DateTime data,
    required EstadoSync estado,
    Categoria? categoria,
  }) async {
    await (_db.update(
      _db.despesas,
    )..where((d) => d.idLocal.equals(atual.idLocal!))).write(
      DespesasCompanion(
        descricao: Value(descricao),
        valor: Value(valor),
        data: Value(data),
        categoria: Value(categoria?.valorApi),
        estadoSync: Value(estado),
      ),
    );

    return atual.copyWith(
      descricao: descricao,
      valor: valor,
      data: data,
      categoria: categoria,
      estadoSync: estado,
    );
  }

  Future<Despesa> marcarDespesaParaExclusao(Despesa despesa) async {
    await (_db.update(
      _db.despesas,
    )..where((d) => d.idLocal.equals(despesa.idLocal!))).write(
      const DespesasCompanion(estadoSync: Value(EstadoSync.exclusaoPendente)),
    );
    return despesa.copyWith(estadoSync: EstadoSync.exclusaoPendente);
  }

  Future<Despesa> marcarDespesaSincronizada(
    Despesa local,
    Despesa daApi,
  ) async {
    await (_db.update(
      _db.despesas,
    )..where((d) => d.idLocal.equals(local.idLocal!))).write(
      DespesasCompanion(
        idRemoto: Value(daApi.id),
        descricao: Value(daApi.descricao),
        valor: Value(daApi.valor),
        data: Value(daApi.data),
        categoria: Value(daApi.categoria?.valorApi),
        estadoSync: const Value(EstadoSync.sincronizado),
      ),
    );

    return local.copyWith(
      id: daApi.id,
      descricao: daApi.descricao,
      valor: daApi.valor,
      data: daApi.data,
      categoria: daApi.categoria,
      estadoSync: EstadoSync.sincronizado,
    );
  }

  /// `pagoPorNome` é cópia do nome do usuário: acompanha a renomeação dele.
  Future<void> salvarNomeDoUsuarioNasDespesas(int usuarioId, String nome) {
    return (_db.update(_db.despesas)
          ..where((d) => d.pagoPorId.equals(usuarioId)))
        .write(DespesasCompanion(pagoPorNome: Value(nome)));
  }

  Future<void> apagarDespesa(int idLocal) {
    return (_db.delete(
      _db.despesas,
    )..where((d) => d.idLocal.equals(idLocal))).go();
  }

  /// Na primeira página, o que o servidor não mandou é considerado apagado lá.
  Future<void> salvarDespesasDaApi(
    int grupoLocal,
    List<Despesa> despesas, {
    required bool primeiraPagina,
  }) async {
    // Sem o grupo em cache não há onde pendurar a despesa. Acontece se alguém
    // abrir o detalhe sem a lista ter sincronizado antes.
    if (await _grupo(grupoLocal) == null) return;

    await _db.transaction(() async {
      for (final despesa in despesas) {
        await _upsert(grupoLocal, despesa);
      }
      if (primeiraPagina) await _apagarSumidos(grupoLocal, despesas);
    });
  }

  Future<void> _upsert(int grupoLocal, Despesa despesa) async {
    final existente = await (_db.select(
      _db.despesas,
    )..where((d) => d.idRemoto.equals(despesa.id!))).getSingleOrNull();

    // Linha suja não é tocada: o que o usuário escreveu offline sobe depois e
    // é ele que deve prevalecer.
    if (existente != null && existente.estadoSync.pendente) return;

    if (existente == null) {
      await _db
          .into(_db.despesas)
          .insert(
            DespesasCompanion.insert(
              idRemoto: Value(despesa.id),
              grupoLocal: grupoLocal,
              descricao: despesa.descricao,
              valor: despesa.valor,
              data: despesa.data,
              categoria: Value(despesa.categoria?.valorApi),
              pagoPorId: despesa.pagoPor.id,
              pagoPorNome: despesa.pagoPor.nome,
              estadoSync: EstadoSync.sincronizado,
            ),
          );
      return;
    }

    await (_db.update(
      _db.despesas,
    )..where((d) => d.idLocal.equals(existente.idLocal))).write(
      DespesasCompanion(
        descricao: Value(despesa.descricao),
        valor: Value(despesa.valor),
        data: Value(despesa.data),
        categoria: Value(despesa.categoria?.valorApi),
        pagoPorId: Value(despesa.pagoPor.id),
        pagoPorNome: Value(despesa.pagoPor.nome),
        estadoSync: const Value(EstadoSync.sincronizado),
      ),
    );
  }

  Future<void> _apagarSumidos(int grupoLocal, List<Despesa> recebidas) {
    final ids = recebidas.map((d) => d.id!).toList();
    final apagar = _db.delete(_db.despesas);

    Expression<bool> doGrupoJaSincronizado($DespesasTable d) =>
        d.grupoLocal.equals(grupoLocal) &
        d.idRemoto.isNotNull() &
        d.estadoSync.equalsValue(EstadoSync.sincronizado);

    if (ids.isEmpty) {
      apagar.where(doGrupoJaSincronizado);
    } else {
      apagar.where((d) => doGrupoJaSincronizado(d) & d.idRemoto.isNotIn(ids));
    }
    return apagar.go();
  }

  Future<DespesaLinha?> _linha(int idLocal) {
    return (_db.select(
      _db.despesas,
    )..where((d) => d.idLocal.equals(idLocal))).getSingleOrNull();
  }

  Future<GrupoLinha?> _grupo(int idLocal) {
    return (_db.select(
      _db.grupos,
    )..where((g) => g.idLocal.equals(idLocal))).getSingleOrNull();
  }

  Despesa _paraModelo(DespesaLinha linha, int? grupoRemoto, String grupoNome) {
    return Despesa(
      id: linha.idRemoto,
      idLocal: linha.idLocal,
      descricao: linha.descricao,
      valor: linha.valor,
      data: linha.data,
      categoria: Categoria.deJson(linha.categoria),
      grupoId: grupoRemoto,
      grupoLocal: linha.grupoLocal,
      grupoNome: grupoNome,
      pagoPor: UsuarioResumo(id: linha.pagoPorId, nome: linha.pagoPorNome),
      estadoSync: linha.estadoSync,
      chaveIdempotencia: linha.chaveIdempotencia,
    );
  }
}
