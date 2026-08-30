import 'package:drift/drift.dart';

import 'package:allypay_app/database/app_database.dart';
import 'package:allypay_app/model/auth/usuario_resumo.dart';
import 'package:allypay_app/model/grupo/grupo.dart';
import 'package:allypay_app/model/sync/estado_sync.dart';

class GrupoRepository {
  const GrupoRepository(this._db);

  final AppDatabase _db;

  /// Exclusão pendente fica de fora: para o usuário o grupo já sumiu.
  Future<List<Grupo>> buscarGrupos() async {
    final linhas =
        await (_db.select(_db.grupos)
              ..where(
                (g) =>
                    g.estadoSync.equalsValue(EstadoSync.exclusaoPendente).not(),
              )
              ..orderBy([(g) => OrderingTerm(expression: g.nomeGrupo.lower())]))
            .get();
    if (linhas.isEmpty) return const [];

    final participantes = await _db.select(_db.participantes).get();
    final porGrupo = <int, List<UsuarioResumo>>{};
    for (final participante in participantes) {
      porGrupo
          .putIfAbsent(participante.grupoLocal, () => [])
          .add(
            UsuarioResumo(id: participante.usuarioId, nome: participante.nome),
          );
    }

    return [
      for (final linha in linhas)
        _paraModelo(linha, porGrupo[linha.idLocal] ?? const []),
    ];
  }

  Future<List<Grupo>> buscarGruposPendentes() async {
    final linhas =
        await (_db.select(_db.grupos)
              ..where(
                (g) => g.estadoSync.equalsValue(EstadoSync.criacaoPendente),
              )
              ..orderBy([(g) => OrderingTerm.asc(g.idLocal)]))
            .get();

    return [
      for (final linha in linhas)
        _paraModelo(linha, await _buscarParticipantes(linha.idLocal)),
    ];
  }

  Future<Grupo?> buscarGrupoPorIdLocal(int idLocal) async {
    final linha = await _linha(idLocal);
    if (linha == null) return null;
    return _paraModelo(linha, await _buscarParticipantes(idLocal));
  }

  /// Id do grupo no servidor, ou `null` se ele ainda não subiu. É o que os
  /// outros services consultam para saber se já existe URL para onde mandar.
  Future<int?> buscarIdRemotoDoGrupo(int idLocal) async =>
      (await _linha(idLocal))?.idRemoto;

  /// Quem cria já entra como participante — é o que a API faz do lado dela.
  Future<int> salvarCriacaoDoGrupo({
    required String nomeGrupo,
    required UsuarioResumo dono,
    required String chaveIdempotencia,
  }) {
    return _db.transaction(() async {
      final idLocal = await _db
          .into(_db.grupos)
          .insert(
            GruposCompanion.insert(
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
            ),
          );
      return idLocal;
    });
  }

  Future<void> salvarEdicaoDoGrupo(int idLocal, String nomeGrupo) {
    return (_db.update(_db.grupos)..where((g) => g.idLocal.equals(idLocal)))
        .write(GruposCompanion(nomeGrupo: Value(nomeGrupo)));
  }

  Future<void> marcarGrupoSincronizado(int idLocal, Grupo daApi) async {
    await (_db.update(
      _db.grupos,
    )..where((g) => g.idLocal.equals(idLocal))).write(
      GruposCompanion(
        idRemoto: Value(daApi.id),
        nomeGrupo: Value(daApi.nomeGrupo),
        donoId: Value(daApi.dono?.id),
        donoNome: Value(daApi.dono?.nome),
        estadoSync: const Value(EstadoSync.sincronizado),
      ),
    );
    await _salvarParticipantes(idLocal, daApi.participantes);
  }

  /// O nome do usuário está copiado em `participantes` e no dono do grupo.
  /// Reescreve as duas quando ele se renomeia, para o cache não exibir o nome
  /// antigo até a próxima sincronização.
  Future<void> salvarNomeDoUsuarioNosGrupos(int usuarioId, String nome) async {
    await (_db.update(_db.participantes)
          ..where((p) => p.usuarioId.equals(usuarioId)))
        .write(ParticipantesCompanion(nome: Value(nome)));

    await (_db.update(_db.grupos)..where((g) => g.donoId.equals(usuarioId)))
        .write(GruposCompanion(donoNome: Value(nome)));
  }

  /// Apaga o grupo e tudo que pendurava nele. Despesas e acertos não têm chave
  /// estrangeira de propósito — para nunca bloquear o que o usuário escreveu —
  /// então a limpeza é explícita.
  Future<void> apagarGrupoComFilhos(int idLocal) {
    return _db.transaction(() async {
      await (_db.delete(
        _db.despesas,
      )..where((d) => d.grupoLocal.equals(idLocal))).go();
      await (_db.delete(
        _db.pagamentos,
      )..where((p) => p.grupoLocal.equals(idLocal))).go();
      await (_db.delete(
        _db.grupos,
      )..where((g) => g.idLocal.equals(idLocal))).go();
    });
  }

  Future<void> salvarGrupoDaApi(Grupo grupo) =>
      salvarGruposDaApi([grupo], primeiraPagina: false);

  /// Na primeira página, o que o servidor não mandou saiu do ar para este
  /// usuário.
  Future<void> salvarGruposDaApi(
    List<Grupo> grupos, {
    required bool primeiraPagina,
  }) async {
    await _db.transaction(() async {
      for (final grupo in grupos) {
        final idLocal = await _upsert(grupo);
        if (idLocal != null) {
          await _salvarParticipantes(idLocal, grupo.participantes);
        }
      }
      if (primeiraPagina) await _apagarSumidos(grupos);
    });
  }

  /// Devolve o idLocal gravado, ou null quando a linha local está pendente e
  /// não deve ser tocada: o que o usuário escreveu offline sobe depois e é ele
  /// que deve prevalecer.
  Future<int?> _upsert(Grupo grupo) async {
    final existente = await (_db.select(
      _db.grupos,
    )..where((g) => g.idRemoto.equals(grupo.id!))).getSingleOrNull();

    if (existente == null) {
      return _db
          .into(_db.grupos)
          .insert(
            GruposCompanion.insert(
              idRemoto: Value(grupo.id),
              nomeGrupo: grupo.nomeGrupo,
              donoId: Value(grupo.dono?.id),
              donoNome: Value(grupo.dono?.nome),
              estadoSync: EstadoSync.sincronizado,
            ),
          );
    }

    if (existente.estadoSync.pendente) return null;

    await (_db.update(
      _db.grupos,
    )..where((g) => g.idLocal.equals(existente.idLocal))).write(
      GruposCompanion(
        nomeGrupo: Value(grupo.nomeGrupo),
        donoId: Value(grupo.dono?.id),
        donoNome: Value(grupo.dono?.nome),
        estadoSync: const Value(EstadoSync.sincronizado),
      ),
    );
    return existente.idLocal;
  }

  Future<void> _salvarParticipantes(
    int grupoLocal,
    List<UsuarioResumo> participantes,
  ) async {
    await (_db.delete(
      _db.participantes,
    )..where((p) => p.grupoLocal.equals(grupoLocal))).go();

    await _db.batch((batch) {
      batch.insertAll(_db.participantes, [
        for (final participante in participantes)
          ParticipantesCompanion.insert(
            grupoLocal: grupoLocal,
            usuarioId: participante.id,
            nome: participante.nome,
          ),
      ]);
    });
  }

  Future<void> _apagarSumidos(List<Grupo> recebidos) async {
    final ids = recebidos.map((g) => g.id!).toList();

    final sumidos =
        await (_db.select(_db.grupos)..where(
              (g) =>
                  g.idRemoto.isNotNull() &
                  g.estadoSync.equalsValue(EstadoSync.sincronizado) &
                  (ids.isEmpty
                      ? const Constant(true)
                      : g.idRemoto.isNotIn(ids)),
            ))
            .get();

    for (final grupo in sumidos) {
      await apagarGrupoComFilhos(grupo.idLocal);
    }
  }

  Future<GrupoLinha?> _linha(int idLocal) {
    return (_db.select(
      _db.grupos,
    )..where((g) => g.idLocal.equals(idLocal))).getSingleOrNull();
  }

  Future<List<UsuarioResumo>> _buscarParticipantes(int grupoLocal) async {
    final linhas = await (_db.select(
      _db.participantes,
    )..where((p) => p.grupoLocal.equals(grupoLocal))).get();
    return [
      for (final linha in linhas)
        UsuarioResumo(id: linha.usuarioId, nome: linha.nome),
    ];
  }

  Grupo _paraModelo(GrupoLinha linha, List<UsuarioResumo> participantes) {
    return Grupo(
      id: linha.idRemoto,
      idLocal: linha.idLocal,
      nomeGrupo: linha.nomeGrupo,
      dono: linha.donoId == null
          ? null
          : UsuarioResumo(id: linha.donoId!, nome: linha.donoNome ?? ''),
      participantes: participantes,
      estadoSync: linha.estadoSync,
      chaveIdempotencia: linha.chaveIdempotencia,
    );
  }
}
