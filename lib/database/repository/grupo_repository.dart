import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import 'package:allypay_app/core/network/api_exception.dart';
import 'package:allypay_app/core/utils/identificador.dart';
import 'package:allypay_app/database/app_database.dart';
import 'package:allypay_app/model/auth/usuario_resumo.dart';
import 'package:allypay_app/model/grupo/grupo.dart';
import 'package:allypay_app/model/pagina.dart';
import 'package:allypay_app/model/sync/estado_sync.dart';
import 'package:allypay_app/service/grupo_service.dart';

class GrupoRepository {
  const GrupoRepository(this._service, this._db);

  final GrupoService _service;
  final AppDatabase _db;

  /// O que já está no aparelho, incluindo o que foi criado offline. Não depende
  /// de rede e não lança [ApiException].
  Future<List<Grupo>> lerCache() async {
    final linhas =
        await (_db.select(_db.grupos)
              ..where(
                (g) =>
                    g.estadoSync
                        .equalsValue(EstadoSync.exclusaoPendente)
                        .not(),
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

  Future<Grupo?> lerCacheDeUm(int idLocal) async {
    final linha = await _porLinha(idLocal);
    if (linha == null) return null;
    return _paraModelo(linha, await _participantesDe(idLocal));
  }

  /// Busca na API e reescreve o cache com o que veio.
  Future<Pagina<Grupo>> sincronizar({int page = 0}) async {
    final pagina = await _service.listar(page: page);
    await _gravar(pagina.content, primeiraPagina: page == 0);
    return pagina;
  }

  /// Todas as páginas de grupos. O dashboard soma os saldos de todos, então
  /// meia lista daria um número errado.
  Future<void> sincronizarTudo() async {
    var pagina = 0;
    while (pagina < 50) {
      final proxima = (await sincronizar(page: pagina)).proximaPagina;
      if (proxima == null) return;
      pagina = proxima;
    }
  }

  /// Grupo que ainda não subiu não tem o que buscar: devolve o que está local.
  Future<Grupo?> buscar(int idLocal) async {
    final idRemoto = (await _porLinha(idLocal))?.idRemoto;
    if (idRemoto == null) return lerCacheDeUm(idLocal);

    await salvar(await _service.buscar(idRemoto));
    return lerCacheDeUm(idLocal);
  }

  /// Grava primeiro, manda depois: o grupo nasce no aparelho, com o criador já
  /// dentro dele, e sobe quando der.
  Future<Grupo> criar(String nomeGrupo, {required UsuarioResumo dono}) async {
    final idLocal = await _db.transaction(() async {
      final novo = await _db
          .into(_db.grupos)
          .insert(
            GruposCompanion.insert(
              nomeGrupo: nomeGrupo,
              donoId: Value(dono.id),
              donoNome: Value(dono.nome),
              estadoSync: EstadoSync.criacaoPendente,
              chaveIdempotencia: Value(Identificador.uuidV4()),
            ),
          );
      // Quem cria já participa — é o que a API faz do lado dela.
      await _db
          .into(_db.participantes)
          .insert(
            ParticipantesCompanion.insert(
              grupoLocal: novo,
              usuarioId: dono.id,
              nome: dono.nome,
            ),
          );
      return novo;
    });

    try {
      await enviarPendente(idLocal);
    } on ApiException catch (e) {
      if (!e.falhaDeRede) {
        await _apagarLocal(idLocal);
        rethrow;
      }
    }
    return (await lerCacheDeUm(idLocal))!;
  }

  /// Renomear um grupo que ainda não subiu é só trocar o nome do rascunho.
  Future<Grupo> renomear(int idLocal, String nomeGrupo) async {
    final linha = await _porLinha(idLocal);
    if (linha == null) {
      throw ApiException.inesperada(StateError('Grupo fora do cache.'));
    }

    if (linha.idRemoto == null) {
      await (_db.update(
        _db.grupos,
      )..where((g) => g.idLocal.equals(idLocal))).write(
        GruposCompanion(nomeGrupo: Value(nomeGrupo)),
      );
      return (await lerCacheDeUm(idLocal))!;
    }

    await salvar(await _service.renomear(linha.idRemoto!, nomeGrupo));
    return (await lerCacheDeUm(idLocal))!;
  }

  Future<Grupo> adicionarParticipante(int idLocal, String email) async {
    final idRemoto = await _exigirIdRemoto(idLocal);
    await salvar(await _service.adicionarParticipante(idRemoto, email));
    return (await lerCacheDeUm(idLocal))!;
  }

  Future<Grupo> removerParticipante(int idLocal, int usuarioId) async {
    final idRemoto = await _exigirIdRemoto(idLocal);
    await salvar(await _service.removerParticipante(idRemoto, usuarioId));
    return (await lerCacheDeUm(idLocal))!;
  }

  /// Grupo que nunca subiu morre no aparelho, com o que estava dentro dele.
  Future<void> excluir(int idLocal) async {
    final linha = await _porLinha(idLocal);
    if (linha == null) return;

    if (linha.idRemoto != null) {
      await _service.excluir(linha.idRemoto!);
    }
    await _apagarLocal(idLocal);
  }

  /// Sobe o grupo criado offline. As despesas e acertos dele esperam por este
  /// momento: sem id remoto, eles não têm para onde ir.
  Future<void> enviarPendente(int idLocal) async {
    final linha = await _porLinha(idLocal);
    if (linha == null || linha.estadoSync != EstadoSync.criacaoPendente) return;

    try {
      final criado = await _service.criar(
        linha.nomeGrupo,
        chaveIdempotencia: linha.chaveIdempotencia,
      );
      await (_db.update(
        _db.grupos,
      )..where((g) => g.idLocal.equals(idLocal))).write(
        GruposCompanion(
          idRemoto: Value(criado.id),
          nomeGrupo: Value(criado.nomeGrupo),
          donoId: Value(criado.dono?.id),
          donoNome: Value(criado.dono?.nome),
          estadoSync: const Value(EstadoSync.sincronizado),
          tentativas: const Value(0),
          ultimoErro: const Value(null),
        ),
      );
      await _regravarParticipantes(idLocal, criado.participantes);
    } on ApiException catch (e) {
      await _registrarTentativa(idLocal, e);
      rethrow;
    }
  }

  Future<void> enviarPendentes() async {
    final pendentes =
        await (_db.select(_db.grupos)
              ..where(
                (g) =>
                    g.estadoSync.equalsValue(EstadoSync.criacaoPendente),
              )
              ..orderBy([(g) => OrderingTerm.asc(g.idLocal)]))
            .get();

    for (final pendente in pendentes) {
      try {
        await enviarPendente(pendente.idLocal);
      } on ApiException catch (e) {
        debugPrint('Grupo ${pendente.idLocal} não subiu: ${e.message}');
      }
    }
  }

  /// Guarda no cache uma alteração que já subiu.
  Future<void> salvar(Grupo grupo) => _gravar([grupo], primeiraPagina: false);

  Future<int> _exigirIdRemoto(int idLocal) async {
    final idRemoto = (await _porLinha(idLocal))?.idRemoto;
    if (idRemoto == null) {
      throw const ApiException(
        tipo: TipoFalha.semConexao,
        message: 'Este grupo ainda não subiu. Conecte-se e tente de novo.',
      );
    }
    return idRemoto;
  }

  Future<void> _registrarTentativa(int idLocal, ApiException erro) async {
    final linha = await _porLinha(idLocal);
    if (linha == null) return;
    await (_db.update(
      _db.grupos,
    )..where((g) => g.idLocal.equals(idLocal))).write(
      GruposCompanion(
        tentativas: Value(linha.tentativas + 1),
        ultimoErro: Value(erro.message),
      ),
    );
  }

  /// Apaga o grupo e tudo que pendurava nele. Despesas e acertos não têm chave
  /// estrangeira de propósito (para nunca bloquear o que o usuário escreveu),
  /// então a limpeza é explícita.
  Future<void> _apagarLocal(int idLocal) {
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

  Future<void> _gravar(
    List<Grupo> grupos, {
    required bool primeiraPagina,
  }) async {
    await _db.transaction(() async {
      for (final grupo in grupos) {
        final idLocal = await _upsert(grupo);
        if (idLocal != null) {
          await _regravarParticipantes(idLocal, grupo.participantes);
        }
      }
      // A primeira página é o começo autoritativo da lista: o que o servidor
      // não devolveu saiu do ar para este usuário.
      if (primeiraPagina) await _apagarSumidos(grupos);
    });
  }

  Future<GrupoLinha?> _porLinha(int idLocal) {
    return (_db.select(
      _db.grupos,
    )..where((g) => g.idLocal.equals(idLocal))).getSingleOrNull();
  }

  Future<GrupoLinha?> _grupoPorIdRemoto(int idRemoto) {
    return (_db.select(
      _db.grupos,
    )..where((g) => g.idRemoto.equals(idRemoto))).getSingleOrNull();
  }

  Future<List<UsuarioResumo>> _participantesDe(int grupoLocal) async {
    final linhas = await (_db.select(
      _db.participantes,
    )..where((p) => p.grupoLocal.equals(grupoLocal))).get();
    return [
      for (final linha in linhas)
        UsuarioResumo(id: linha.usuarioId, nome: linha.nome),
    ];
  }

  /// Devolve o idLocal gravado, ou null quando a linha local é mais nova que a
  /// cópia do servidor e não deve ser tocada.
  Future<int?> _upsert(Grupo grupo) async {
    final existente = await _grupoPorIdRemoto(grupo.id!);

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

  Future<void> _regravarParticipantes(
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

    // Só o que veio do servidor: o que ainda está pendente de envio é trabalho
    // do usuário e não pode sumir por não estar na resposta.
    final sumidos =
        await (_db.select(_db.grupos)..where(
              (g) =>
                  g.idRemoto.isNotNull() &
                  g.estadoSync.equalsValue(EstadoSync.sincronizado) &
                  (ids.isEmpty ? const Constant(true) : g.idRemoto.isNotIn(ids)),
            ))
            .get();

    for (final grupo in sumidos) {
      await _apagarLocal(grupo.idLocal);
    }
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
    );
  }
}
