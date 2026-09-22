import "package:drift/drift.dart";

import "package:allypay_app/database/app_database.dart";
import "package:allypay_app/model/auth/usuario_resumo.dart";
import "package:allypay_app/model/despesa/categoria.dart";
import "package:allypay_app/model/despesa/despesa.dart";
import "package:allypay_app/model/sync/estado_sync.dart";

class DespesaRepository {
  const DespesaRepository(this._db);

  final AppDatabase _db;

  /// Exclusão pendente fica de fora: para o usuário ela já sumiu.
  Future<List<Despesa>> buscarDespesasDoGrupo(int grupoLocal) async {
    final grupo = await _grupo(grupoLocal);
    if (grupo == null) {
      return const [];
    }

    final linhas =
        await (_db.select(_db.despesas)
              ..where(
                (d) => d.grupoLocal.equals(grupoLocal) & d.estadoSync.equalsValue(EstadoSync.exclusaoPendente).not(),
              )
              ..orderBy([(d) => OrderingTerm.desc(d.data), (d) => OrderingTerm.desc(d.idRemoto)]))
            .get();

    final divididaPor = await _buscarParticipantesDe(linhas);

    return [
      for (final linha in linhas)
        _paraModelo(linha, grupo.idRemoto, grupo.nomeGrupo, divididaPor[linha.idLocal] ?? const []),
    ];
  }

  Future<List<Despesa>> buscarDespesasPendentesDoGrupo(int grupoLocal) async {
    final grupo = await _grupo(grupoLocal);
    if (grupo == null) {
      return const [];
    }

    final linhas =
        await (_db.select(_db.despesas)
              ..where((d) => d.grupoLocal.equals(grupoLocal) & d.estadoSync.equalsValue(EstadoSync.sincronizado).not())
              ..orderBy([(d) => OrderingTerm.asc(d.idLocal)]))
            .get();

    final divididaPor = await _buscarParticipantesDe(linhas);

    return [
      for (final linha in linhas)
        _paraModelo(linha, grupo.idRemoto, grupo.nomeGrupo, divididaPor[linha.idLocal] ?? const []),
    ];
  }

  Future<Despesa?> buscarDespesaPorIdLocal(int idLocal) async {
    final linha = await _linha(idLocal);
    if (linha == null) {
      return null;
    }
    final grupo = await _grupo(linha.grupoLocal);
    return _paraModelo(linha, grupo?.idRemoto, grupo?.nomeGrupo ?? "", await _buscarParticipantes(idLocal));
  }

  Future<Set<int>> buscarIdsRemotosDasDespesas(int grupoLocal) async {
    final linhas = await (_db.select(
      _db.despesas,
    )..where((d) => d.grupoLocal.equals(grupoLocal) & d.idRemoto.isNotNull())).get();
    return {for (final linha in linhas) linha.idRemoto!};
  }

  Future<Despesa> salvarCriacaoDaDespesa({
    required int grupoLocal,
    required UsuarioResumo autor,
    required String descricao,
    required double valor,
    required DateTime data,
    required String chaveIdempotencia,
    required List<int> participantesIds,
    Categoria? categoria,
  }) async {
    final idLocal = await _db.transaction(() async {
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
      await _salvarParticipantesDespesa(idLocal, participantesIds);
      return idLocal;
    });

    final grupo = await _grupo(grupoLocal);
    return Despesa(
      idLocal: idLocal,
      descricao: descricao,
      valor: valor,
      data: data,
      categoria: categoria,
      grupoId: grupo?.idRemoto,
      grupoLocal: grupoLocal,
      grupoNome: grupo?.nomeGrupo ?? "",
      pagoPor: autor,
      participantesIds: participantesIds,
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
    await (_db.update(_db.despesas)..where((d) => d.idLocal.equals(atual.idLocal!))).write(
      DespesasCompanion(
        descricao: Value(descricao),
        valor: Value(valor),
        data: Value(data),
        categoria: Value(categoria?.valorApi),
        estadoSync: Value(estado),
      ),
    );

    return atual.copyWith(descricao: descricao, valor: valor, data: data, categoria: categoria, estadoSync: estado);
  }

  Future<Despesa> marcarDespesaParaExclusao(Despesa despesa) async {
    await (_db.update(_db.despesas)..where((d) => d.idLocal.equals(despesa.idLocal!))).write(
      const DespesasCompanion(estadoSync: Value(EstadoSync.exclusaoPendente)),
    );
    return despesa.copyWith(estadoSync: EstadoSync.exclusaoPendente);
  }

  Future<Despesa> marcarDespesaSincronizada(Despesa local, Despesa daApi) async {
    await (_db.update(_db.despesas)..where((d) => d.idLocal.equals(local.idLocal!))).write(
      DespesasCompanion(
        idRemoto: Value(daApi.id),
        descricao: Value(daApi.descricao),
        valor: Value(daApi.valor),
        data: Value(daApi.data),
        categoria: Value(daApi.categoria?.valorApi),
        estadoSync: const Value(EstadoSync.sincronizado),
      ),
    );
    // Quem divide é decisão do servidor, mas quase sempre a foto dele é igual ao
    // palpite local (e na edição é sempre igual). Só reescreve quando mudou.
    if (!_mesmosParticipantes(local.participantesIds, daApi.participantesIds)) {
      await _salvarParticipantesDespesa(local.idLocal!, daApi.participantesIds);
    }

    return local.copyWith(
      id: daApi.id,
      descricao: daApi.descricao,
      valor: daApi.valor,
      data: daApi.data,
      categoria: daApi.categoria,
      participantesIds: daApi.participantesIds,
      estadoSync: EstadoSync.sincronizado,
    );
  }

  /// `pagoPorNome` é cópia do nome do usuário: acompanha a renomeação dele.
  Future<void> salvarNomeDoUsuarioNasDespesas(int usuarioId, String nome) {
    return (_db.update(
      _db.despesas,
    )..where((d) => d.pagoPorId.equals(usuarioId))).write(DespesasCompanion(pagoPorNome: Value(nome)));
  }

  /// Quem divide a despesa some junto, pela cascade da chave estrangeira.
  Future<void> apagarDespesa(int idLocal) {
    return (_db.delete(_db.despesas)..where((d) => d.idLocal.equals(idLocal))).go();
  }

  /// Só grava: uma página sozinha não diz o que foi apagado no servidor.
  Future<void> salvarDespesasDaApi(int grupoLocal, List<Despesa> despesas) async {
    // Sem o grupo em cache não há onde pendurar a despesa. Acontece se alguém
    // abrir o detalhe sem a lista ter sincronizado antes.
    if (await _grupo(grupoLocal) == null) {
      return;
    }

    await _db.transaction(() async {
      for (final despesa in despesas) {
        await _upsert(grupoLocal, despesa);
      }
    });
  }

  /// Linha suja fica: ela ainda tem o que mandar ao servidor.
  Future<void> apagarDespesasSumidas(int grupoLocal, Set<int> idsRemotos) async {
    if (idsRemotos.isEmpty) {
      return;
    }

    await (_db.delete(_db.despesas)..where(
          (d) =>
              d.grupoLocal.equals(grupoLocal) &
              d.idRemoto.isIn(idsRemotos) &
              d.estadoSync.equalsValue(EstadoSync.sincronizado),
        ))
        .go();
  }

  Future<void> _upsert(int grupoLocal, Despesa despesa) async {
    // Dentro do grupo, não no banco inteiro: a mesma despesa do servidor existe
    // uma vez em cada cópia local do grupo, uma por conta do aparelho.
    final existente = await (_db.select(
      _db.despesas,
    )..where((d) => d.grupoLocal.equals(grupoLocal) & d.idRemoto.equals(despesa.id!))).getSingleOrNull();

    // Linha suja não é tocada: o que o usuário escreveu offline sobe depois e
    // é ele que deve prevalecer.
    if (existente != null && existente.estadoSync.pendente) {
      return;
    }

    if (existente == null) {
      final idLocal = await _db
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
      await _salvarParticipantesDespesa(idLocal, despesa.participantesIds);
      return;
    }

    await (_db.update(_db.despesas)..where((d) => d.idLocal.equals(existente.idLocal))).write(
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

    // A foto é congelada na criação: depois da primeira gravação o servidor
    // manda sempre a mesma. Ler para comparar sai mais barato que apagar e
    // gravar tudo de novo a cada sincronização.
    final atuais = await _buscarParticipantes(existente.idLocal);
    if (!_mesmosParticipantes(atuais, despesa.participantesIds)) {
      await _salvarParticipantesDespesa(existente.idLocal, despesa.participantesIds);
    }
  }

  Future<DespesaLinha?> _linha(int idLocal) {
    return (_db.select(_db.despesas)..where((d) => d.idLocal.equals(idLocal))).getSingleOrNull();
  }

  Future<GrupoLinha?> _grupo(int idLocal) {
    return (_db.select(_db.grupos)..where((g) => g.idLocal.equals(idLocal))).getSingleOrNull();
  }

  Future<Map<int, List<int>>> _buscarParticipantesDe(List<DespesaLinha> linhas) async {
    if (linhas.isEmpty) {
      return const {};
    }

    final ids = [for (final linha in linhas) linha.idLocal];
    final participantes = await (_db.select(_db.despesaParticipantes)..where((p) => p.idDespesaLocal.isIn(ids))).get();

    final porDespesa = <int, List<int>>{}; // idDespesa, idsParticipante
    for (final participante in participantes) {
      porDespesa.putIfAbsent(participante.idDespesaLocal, () => []).add(participante.usuarioId);
    }
    return porDespesa;
  }

  Future<List<int>> _buscarParticipantes(int despesaLocal) async {
    final linhas = await (_db.select(
      _db.despesaParticipantes,
    )..where((p) => p.idDespesaLocal.equals(despesaLocal))).get();
    return [for (final linha in linhas) linha.usuarioId];
  }

  Future<void> _salvarParticipantesDespesa(int despesaLocal, List<int> usuariosIds) async {
    await (_db.delete(_db.despesaParticipantes)..where((p) => p.idDespesaLocal.equals(despesaLocal))).go();

    await _db.batch((batch) {
      batch.insertAll(_db.despesaParticipantes, [
        for (final usuarioId in usuariosIds)
          DespesaParticipantesCompanion.insert(idDespesaLocal: despesaLocal, usuarioId: usuarioId),
      ]);
    });
  }

  /// Compara como conjunto: a ordem dos ids não importa para quem divide.
  bool _mesmosParticipantes(List<int> a, List<int> b) {
    final conjuntoA = a.toSet();
    final conjuntoB = b.toSet();
    return conjuntoA.length == conjuntoB.length && conjuntoA.containsAll(conjuntoB);
  }

  Despesa _paraModelo(DespesaLinha linha, int? grupoRemoto, String grupoNome, List<int> participantesIds) {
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
      participantesIds: participantesIds,
      estadoSync: linha.estadoSync,
      chaveIdempotencia: linha.chaveIdempotencia,
    );
  }
}
