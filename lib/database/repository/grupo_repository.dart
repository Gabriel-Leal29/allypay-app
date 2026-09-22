import "package:drift/drift.dart";

import "package:allypay_app/database/app_database.dart";
import "package:allypay_app/model/auth/usuario_resumo.dart";
import "package:allypay_app/model/grupo/grupo.dart";
import "package:allypay_app/model/sync/estado_sync.dart";

class GrupoRepository {
  const GrupoRepository(this._db);

  final AppDatabase _db;

  /// Exclusão pendente fica de fora: para o usuário o grupo já sumiu.
  Future<List<Grupo>> buscarGrupos(int usuarioId) async {
    final linhas =
        await (_db.select(_db.grupos)
              ..where(
                (g) => g.usuarioId.equals(usuarioId) & g.estadoSync.equalsValue(EstadoSync.exclusaoPendente).not(),
              )
              ..orderBy([(g) => OrderingTerm(expression: g.nomeGrupo.lower())]))
            .get();
    if (linhas.isEmpty) {
      return const [];
    }

    final ids = [for (final linha in linhas) linha.idLocal];
    final participantes = await (_db.select(_db.participantes)..where((p) => p.grupoLocal.isIn(ids))).get();
    final porGrupo = <int, List<UsuarioResumo>>{};
    for (final participante in participantes) {
      porGrupo.putIfAbsent(participante.grupoLocal, () => []).add(_participanteNaLinha(participante));
    }

    return [for (final linha in linhas) _paraModelo(linha, porGrupo[linha.idLocal] ?? const [])];
  }

  Future<List<Grupo>> buscarGruposPendentes(int usuarioId) async {
    final linhas =
        await (_db.select(_db.grupos)
              ..where((g) => g.usuarioId.equals(usuarioId) & g.estadoSync.equalsValue(EstadoSync.criacaoPendente))
              ..orderBy([(g) => OrderingTerm.asc(g.idLocal)]))
            .get();
    if (linhas.isEmpty) {
      return const [];
    }

    final ids = [for (final linha in linhas) linha.idLocal];
    final participantes = await (_db.select(_db.participantes)..where((p) => p.grupoLocal.isIn(ids))).get();

    final porGrupo = <int, List<UsuarioResumo>>{};
    for (final participante in participantes) {
      porGrupo.putIfAbsent(participante.grupoLocal, () => []).add(_participanteNaLinha(participante));
    }

    return [for (final linha in linhas) _paraModelo(linha, porGrupo[linha.idLocal] ?? const [])];
  }

  Future<Grupo?> buscarGrupoPorIdLocal(int idLocal) async {
    final linha = await _linha(idLocal);
    if (linha == null) {
      return null;
    }
    return _paraModelo(linha, await _buscarParticipantes(idLocal));
  }

  /// Id do grupo no servidor, ou `null` se ele ainda não subiu. É o que os
  /// outros services consultam para saber se já existe URL para onde mandar.
  Future<int?> buscarIdRemotoDoGrupo(int idLocal) async => (await _linha(idLocal))?.idRemoto;

  Future<List<int>> buscarIdsDosParticipantesDoGrupo(int grupoLocal) async {
    final linhas = await (_db.select(
      _db.participantes,
    )..where((p) => p.grupoLocal.equals(grupoLocal) & p.ativo.equals(true))).get();
    return [for (final linha in linhas) linha.usuarioId];
  }

  /// O caminho inverso: o push chega com o id do servidor.
  Future<int?> buscarIdLocalDoGrupo(int idRemoto, int usuarioId) async {
    final linha = await (_db.select(
      _db.grupos,
    )..where((g) => g.usuarioId.equals(usuarioId) & g.idRemoto.equals(idRemoto))).getSingleOrNull();
    return linha?.idLocal;
  }

  Future<Set<int>> buscarIdsRemotosDosGrupos(int usuarioId) async {
    final linhas = await (_db.select(
      _db.grupos,
    )..where((g) => g.usuarioId.equals(usuarioId) & g.idRemoto.isNotNull())).get();
    return {for (final linha in linhas) linha.idRemoto!};
  }

  /// Quem cria já entra como participante — é o que a API faz do lado dela.
  Future<Grupo> salvarCriacaoDoGrupo({
    required String nomeGrupo,
    required UsuarioResumo dono,
    required String chaveIdempotencia,
  }) async {
    final idLocal = await _db.transaction(() async {
      final idLocal = await _db
          .into(_db.grupos)
          .insert(
            GruposCompanion.insert(
              // Quem cria é quem está logado: o dono do grupo é o dono da linha.
              usuarioId: Value(dono.id),
              nomeGrupo: nomeGrupo,
              donoId: Value(dono.id),
              donoNome: Value(dono.nome),
              estadoSync: EstadoSync.criacaoPendente,
              chaveIdempotencia: Value(chaveIdempotencia),
            ),
          );
      await _db
          .into(_db.participantes)
          .insert(
            ParticipantesCompanion.insert(
              grupoLocal: idLocal,
              usuarioId: dono.id,
              nome: dono.nome,
              fotoUrl: Value(dono.fotoUrl),
            ),
          );
      return idLocal;
    });

    return Grupo(
      idLocal: idLocal,
      nomeGrupo: nomeGrupo,
      dono: dono,
      participantes: [dono],
      estadoSync: EstadoSync.criacaoPendente,
      chaveIdempotencia: chaveIdempotencia,
    );
  }

  Future<Grupo> salvarEdicaoDoGrupo(Grupo atual, String nomeGrupo) async {
    await (_db.update(
      _db.grupos,
    )..where((g) => g.idLocal.equals(atual.idLocal!))).write(GruposCompanion(nomeGrupo: Value(nomeGrupo)));
    return atual.copyWith(nomeGrupo: nomeGrupo);
  }

  Future<Grupo> marcarGrupoSincronizado(Grupo local, Grupo daApi) async {
    await (_db.update(_db.grupos)..where((g) => g.idLocal.equals(local.idLocal!))).write(
      GruposCompanion(
        idRemoto: Value(daApi.id),
        nomeGrupo: Value(daApi.nomeGrupo),
        donoId: Value(daApi.dono?.id),
        donoNome: Value(daApi.dono?.nome),
        estadoSync: const Value(EstadoSync.sincronizado),
      ),
    );
    await _salvarParticipantes(local.idLocal!, daApi.participantes);

    return local.copyWith(
      id: daApi.id,
      nomeGrupo: daApi.nomeGrupo,
      dono: daApi.dono,
      participantes: daApi.participantes,
      estadoSync: EstadoSync.sincronizado,
    );
  }

  /// O nome do usuário está copiado em `participantes` e no dono do grupo.
  /// Reescreve as duas quando ele se renomeia, para o cache não exibir o nome
  /// antigo até a próxima sincronização.
  Future<void> salvarNomeDoUsuarioNosGrupos(int usuarioId, String nome) async {
    await (_db.update(
      _db.participantes,
    )..where((p) => p.usuarioId.equals(usuarioId))).write(ParticipantesCompanion(nome: Value(nome)));

    await (_db.update(
      _db.grupos,
    )..where((g) => g.donoId.equals(usuarioId))).write(GruposCompanion(donoNome: Value(nome)));
  }

  Future<void> salvarFotoDoUsuarioNosGrupos(int usuarioId, String? fotoUrl) {
    return (_db.update(
      _db.participantes,
    )..where((p) => p.usuarioId.equals(usuarioId))).write(ParticipantesCompanion(fotoUrl: Value(fotoUrl)));
  }

  /// Apaga o grupo e tudo que pendurava nele. Despesas e acertos não têm chave
  /// estrangeira de propósito — para nunca bloquear o que o usuário escreveu —
  /// então a limpeza é explícita.
  Future<void> apagarGrupoComFilhos(int idLocal) {
    return _db.transaction(() async {
      await (_db.delete(_db.despesas)..where((d) => d.grupoLocal.equals(idLocal))).go();
      await (_db.delete(_db.pagamentos)..where((p) => p.grupoLocal.equals(idLocal))).go();
      await (_db.delete(_db.grupos)..where((g) => g.idLocal.equals(idLocal))).go();
    });
  }

  /// Procura a linha do grupo **deste usuário** e grava por cima.
  ///
  /// `null` quando a linha local está pendente: o rascunho do usuário vence e
  /// nada foi gravado.
  Future<Grupo?> salvarGrupoDaApi(Grupo grupo, int usuarioId) {
    return _db.transaction(() async {
      final salvo = await _upsert(grupo, usuarioId);
      if (salvo != null) {
        await _salvarParticipantes(salvo.idLocal!, grupo.participantes);
      }
      return salvo;
    });
  }

  /// Quando a linha já é conhecida (a tela veio dela), não há o que procurar:
  /// grava direto, sem passar pelo dono.
  Future<Grupo?> salvarGrupoDaApiNaLinha(int idLocal, Grupo daApi) {
    return _db.transaction(() async {
      final existente = await _linha(idLocal);
      if (existente == null) {
        return null;
      }

      final salvo = await _gravarPorCima(existente, daApi);
      if (salvo != null) {
        await _salvarParticipantes(idLocal, daApi.participantes);
      }
      return salvo;
    });
  }

  /// Só grava: uma página sozinha não diz o que saiu do ar no servidor.
  Future<void> salvarGruposDaApi(List<Grupo> grupos, int usuarioId) async {
    await _db.transaction(() async {
      for (final grupo in grupos) {
        final salvo = await _upsert(grupo, usuarioId);
        if (salvo != null) {
          await _salvarParticipantes(salvo.idLocal!, grupo.participantes);
        }
      }
    });
  }

  /// Grupo sumido leva junto o que pendurava nele. Linha suja fica: ela ainda
  /// tem o que mandar ao servidor.
  Future<void> apagarGruposSumidos(Set<int> idsRemotos, int usuarioId) async {
    if (idsRemotos.isEmpty) {
      return;
    }

    final sumidos =
        await (_db.select(_db.grupos)..where(
              (g) =>
                  g.usuarioId.equals(usuarioId) &
                  g.idRemoto.isIn(idsRemotos) &
                  g.estadoSync.equalsValue(EstadoSync.sincronizado),
            ))
            .get();

    for (final grupo in sumidos) {
      await apagarGrupoComFilhos(grupo.idLocal);
    }
  }

  /// Devolve o grupo como ficou gravado, ou null quando a linha local está
  /// pendente e não deve ser tocada: o que o usuário escreveu offline sobe
  /// depois e é ele que deve prevalecer.
  Future<Grupo?> _upsert(Grupo grupo, int usuarioId) async {
    final existente = await (_db.select(
      _db.grupos,
    )..where((g) => g.usuarioId.equals(usuarioId) & g.idRemoto.equals(grupo.id!))).getSingleOrNull();

    if (existente == null) {
      final idLocal = await _db
          .into(_db.grupos)
          .insert(
            GruposCompanion.insert(
              idRemoto: Value(grupo.id),
              usuarioId: Value(usuarioId),
              nomeGrupo: grupo.nomeGrupo,
              donoId: Value(grupo.dono?.id),
              donoNome: Value(grupo.dono?.nome),
              estadoSync: EstadoSync.sincronizado,
            ),
          );
      return _daApiNaLinha(grupo, idLocal, null);
    }

    return _gravarPorCima(existente, grupo);
  }

  Future<Grupo?> _gravarPorCima(GrupoLinha existente, Grupo daApi) async {
    if (existente.estadoSync.pendente) {
      return null;
    }

    await (_db.update(_db.grupos)..where((g) => g.idLocal.equals(existente.idLocal))).write(
      GruposCompanion(
        nomeGrupo: Value(daApi.nomeGrupo),
        donoId: Value(daApi.dono?.id),
        donoNome: Value(daApi.dono?.nome),
        estadoSync: const Value(EstadoSync.sincronizado),
      ),
    );
    return _daApiNaLinha(daApi, existente.idLocal, existente.chaveIdempotencia);
  }

  Grupo _daApiNaLinha(Grupo daApi, int idLocal, String? chaveIdempotencia) {
    return Grupo(
      id: daApi.id,
      idLocal: idLocal,
      nomeGrupo: daApi.nomeGrupo,
      dono: daApi.dono,
      participantes: daApi.participantes,
      chaveIdempotencia: chaveIdempotencia,
    );
  }

  Future<void> _salvarParticipantes(int grupoLocal, List<UsuarioResumo> participantes) async {
    await (_db.delete(_db.participantes)..where((p) => p.grupoLocal.equals(grupoLocal))).go();

    await _db.batch((batch) {
      batch.insertAll(_db.participantes, [
        for (final participante in participantes)
          ParticipantesCompanion.insert(
            grupoLocal: grupoLocal,
            usuarioId: participante.id,
            nome: participante.nome,
            fotoUrl: Value(participante.fotoUrl),
            ativo: Value(participante.ativo),
          ),
      ]);
    });
  }

  Future<GrupoLinha?> _linha(int idLocal) {
    return (_db.select(_db.grupos)..where((g) => g.idLocal.equals(idLocal))).getSingleOrNull();
  }

  Future<List<UsuarioResumo>> _buscarParticipantes(int grupoLocal) async {
    final linhas = await (_db.select(_db.participantes)..where((p) => p.grupoLocal.equals(grupoLocal))).get();
    return [for (final linha in linhas) _participanteNaLinha(linha)];
  }

  UsuarioResumo _participanteNaLinha(ParticipanteLinha linha) {
    return UsuarioResumo(id: linha.usuarioId, nome: linha.nome, fotoUrl: linha.fotoUrl, ativo: linha.ativo);
  }

  Grupo _paraModelo(GrupoLinha linha, List<UsuarioResumo> participantes) {
    return Grupo(
      id: linha.idRemoto,
      idLocal: linha.idLocal,
      nomeGrupo: linha.nomeGrupo,
      dono: linha.donoId == null ? null : UsuarioResumo(id: linha.donoId!, nome: linha.donoNome ?? ""),
      participantes: participantes,
      estadoSync: linha.estadoSync,
      chaveIdempotencia: linha.chaveIdempotencia,
    );
  }
}
