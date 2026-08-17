import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import 'package:allypay_app/core/network/api_exception.dart';
import 'package:allypay_app/core/utils/datas.dart';
import 'package:allypay_app/core/utils/identificador.dart';
import 'package:allypay_app/database/app_database.dart';
import 'package:allypay_app/model/auth/usuario_resumo.dart';
import 'package:allypay_app/model/despesa/categoria.dart';
import 'package:allypay_app/model/despesa/despesa.dart';
import 'package:allypay_app/model/pagina.dart';
import 'package:allypay_app/model/sync/estado_sync.dart';
import 'package:allypay_app/service/despesa_service.dart';

class DespesaRepository {
  const DespesaRepository(this._service, this._db);

  final DespesaService _service;
  final AppDatabase _db;

  Future<List<Despesa>> lerCache(int grupoLocal) async {
    final grupo = await _grupoPorIdLocal(grupoLocal);
    if (grupo == null) return const [];

    final linhas =
        await (_db.select(_db.despesas)
              // Apagada pelo usuário: some da tela na hora, mesmo que o DELETE
              // ainda não tenha saído do aparelho.
              ..where(
                (d) =>
                    d.grupoLocal.equals(grupo.idLocal) &
                    d.estadoSync
                        .equalsValue(EstadoSync.exclusaoPendente)
                        .not(),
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

  /// Grupo que ainda não subiu não tem despesa no servidor para buscar — o que
  /// existe é só o que está no aparelho.
  Future<Pagina<Despesa>> sincronizar(int grupoLocal, {int page = 0}) async {
    final idRemoto = (await _grupoPorIdLocal(grupoLocal))?.idRemoto;
    if (idRemoto == null) return Pagina.vazia();

    final pagina = await _service.listar(idRemoto, page: page);
    await _gravar(grupoLocal, pagina.content, primeiraPagina: page == 0);
    return pagina;
  }

  /// Todas as páginas, para o cache ficar completo — o resumo é calculado em
  /// cima dele. O teto evita laço infinito se a API nunca disser "última".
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

  /// Grava primeiro, manda depois. Se o app morrer no meio da requisição a
  /// despesa já existe no aparelho e sobe na próxima tentativa
  Future<Despesa> criar(
    int grupoLocal, {
    required UsuarioResumo autor,
    required String descricao,
    required double valor,
    DateTime? data,
    Categoria? categoria,
  }) async {
    final grupo = await _grupoPorIdLocal(grupoLocal);
    if (grupo == null) {
      throw ApiException.inesperada(
        StateError('Grupo nao esta no cache do aparelho.'),
      );
    }

    final idLocal = await _db
        .into(_db.despesas)
        .insert(
          DespesasCompanion.insert(
            grupoLocal: grupo.idLocal,
            descricao: descricao,
            valor: valor,
            data: data ?? DateTime.now(),
            categoria: Value(categoria?.valorApi),
            pagoPorId: autor.id,
            pagoPorNome: autor.nome,
            estadoSync: EstadoSync.criacaoPendente,
            chaveIdempotencia: Value(Identificador.uuidV4()),
          ),
        );

    try {
      await enviarPendente(idLocal);
    } on ApiException catch (e) {
      // Rede fora não é erro do usuário: a despesa fica pendente e sobe depois.
      if (!e.falhaDeRede) {
        // O servidor recusou o conteúdo. Desfaz o rascunho e devolve o erro
        // para o formulário, que ainda está aberto com os dados digitados.
        await _apagarLinha(idLocal);
        rethrow;
      }
    }
    return (await _porIdLocal(idLocal))!;
  }

  /// Grava a alteração e tenta subir. Uma despesa que ainda nem existe no
  /// servidor continua "criação pendente": o que muda é só o conteúdo dela.
  Future<Despesa> editar(
    int idLocal, {
    required String descricao,
    required double valor,
    DateTime? data,
    Categoria? categoria,
  }) async {
    final linha = await _porLinha(idLocal);
    if (linha == null) {
      throw ApiException.inesperada(
        StateError('Despesa nao esta no cache do aparelho.'),
      );
    }

    await (_db.update(
      _db.despesas,
    )..where((d) => d.idLocal.equals(idLocal))).write(
      DespesasCompanion(
        descricao: Value(descricao),
        valor: Value(valor),
        data: Value(data ?? linha.data),
        categoria: Value(categoria?.valorApi),
        estadoSync: Value(
          linha.estadoSync == EstadoSync.criacaoPendente
              ? EstadoSync.criacaoPendente
              : EstadoSync.edicaoPendente,
        ),
      ),
    );

    // Recusa aqui não desfaz nada: a despesa já existia e o valor novo fica
    // pendente com o erro à vista, para o usuário corrigir.
    try {
      await enviarPendente(idLocal);
    } on ApiException catch (e) {
      if (!e.falhaDeRede) rethrow;
    }
    return (await _porIdLocal(idLocal))!;
  }

  /// Some da lista na hora. Se nunca subiu, a linha morre aqui mesmo; se já
  /// existe no servidor, fica marcada até o `DELETE` confirmar.
  Future<void> excluir(int idLocal) async {
    final linha = await _porLinha(idLocal);
    if (linha == null) return;

    if (linha.idRemoto == null) {
      await _apagarLinha(idLocal);
      return;
    }

    await (_db.update(
      _db.despesas,
    )..where((d) => d.idLocal.equals(idLocal))).write(
      const DespesasCompanion(estadoSync: Value(EstadoSync.exclusaoPendente)),
    );

    try {
      await enviarPendente(idLocal);
    } on ApiException catch (e) {
      if (!e.falhaDeRede) rethrow;
    }
  }

  /// Leva uma linha pendente até o servidor. O estado diz qual verbo usar.
  /// Nunca apaga em caso de recusa: sem formulário aberto, a linha guarda o
  /// erro para o usuário decidir.
  Future<void> enviarPendente(int idLocal) async {
    final linha = await _porLinha(idLocal);
    if (linha == null || !linha.estadoSync.pendente) return;

    final grupoRemoto = (await _grupoPorIdLocal(linha.grupoLocal))?.idRemoto;
    // O grupo onde ela foi lançada também está esperando: ela sobe depois dele.
    if (grupoRemoto == null) return;

    try {
      switch (linha.estadoSync) {
        case EstadoSync.criacaoPendente:
          final criada = await _service.criar(
            grupoRemoto,
            descricao: linha.descricao,
            valor: linha.valor,
            data: Datas.paraEnvio(linha.data),
            categoria: Categoria.deJson(linha.categoria),
            chaveIdempotencia: linha.chaveIdempotencia,
          );
          await _marcarSincronizada(idLocal, criada);

        case EstadoSync.edicaoPendente:
          final editada = await _service.editar(
            grupoRemoto,
            linha.idRemoto!,
            descricao: linha.descricao,
            valor: linha.valor,
            data: Datas.paraEnvio(linha.data),
            categoria: Categoria.deJson(linha.categoria),
          );
          await _marcarSincronizada(idLocal, editada);

        case EstadoSync.exclusaoPendente:
          await _service.excluir(grupoRemoto, linha.idRemoto!);
          await _apagarLinha(idLocal);

        case EstadoSync.sincronizado:
          return;
      }
    } on ApiException catch (e) {
      // 404 numa exclusão é sucesso disfarçado: alguém já apagou lá.
      if (linha.estadoSync == EstadoSync.exclusaoPendente &&
          e.tipo == TipoFalha.naoEncontrado) {
        await _apagarLinha(idLocal);
        return;
      }
      await _registrarTentativa(idLocal, e);
      rethrow;
    }
  }

  /// Tenta subir tudo que está pendente no grupo, na ordem de criação.
  Future<void> enviarPendentes(int grupoLocal) async {
    final grupo = await _grupoPorIdLocal(grupoLocal);
    if (grupo == null) return;

    final pendentes =
        await (_db.select(_db.despesas)
              ..where(
                (d) =>
                    d.grupoLocal.equals(grupo.idLocal) &
                    d.estadoSync.equalsValue(EstadoSync.sincronizado).not(),
              )
              ..orderBy([(d) => OrderingTerm.asc(d.idLocal)]))
            .get();

    for (final pendente in pendentes) {
      try {
        await enviarPendente(pendente.idLocal);
      } on ApiException catch (e) {
        // Numa varredura, um item recusado não pode travar a fila inteira: o
        // erro já ficou gravado na linha e os outros seguem.
        debugPrint('Despesa ${pendente.idLocal} não subiu: ${e.message}');
      }
    }
  }

  Future<void> _marcarSincronizada(int idLocal, Despesa despesa) {
    return (_db.update(
      _db.despesas,
    )..where((d) => d.idLocal.equals(idLocal))).write(
      DespesasCompanion(
        idRemoto: Value(despesa.id),
        descricao: Value(despesa.descricao),
        valor: Value(despesa.valor),
        data: Value(despesa.data),
        categoria: Value(despesa.categoria?.valorApi),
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
      _db.despesas,
    )..where((d) => d.idLocal.equals(idLocal))).write(
      DespesasCompanion(
        tentativas: Value(linha.tentativas + 1),
        ultimoErro: Value(erro.message),
      ),
    );
  }

  Future<void> _apagarLinha(int idLocal) {
    return (_db.delete(
      _db.despesas,
    )..where((d) => d.idLocal.equals(idLocal))).go();
  }

  Future<void> _gravar(
    int grupoLocal,
    List<Despesa> despesas, {
    required bool primeiraPagina,
  }) async {
    final grupo = await _grupoPorIdLocal(grupoLocal);
    // Sem o grupo em cache não há onde pendurar a despesa. Acontece se alguém
    // abrir o detalhe sem a lista ter sincronizado antes; a rede segue normal.
    if (grupo == null) return;

    await _db.transaction(() async {
      for (final despesa in despesas) {
        await _upsert(grupo.idLocal, despesa);
      }
      if (primeiraPagina) await _apagarSumidas(grupo.idLocal, despesas);
    });
  }

  Future<void> _upsert(int grupoLocal, Despesa despesa) async {
    final existente = await (_db.select(
      _db.despesas,
    )..where((d) => d.idRemoto.equals(despesa.id!))).getSingleOrNull();

    // O que o usuário escreveu offline vale mais que a cópia do servidor: a
    // versão local sobe na próxima tentativa e é ela que deve prevalecer.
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

  Future<void> _apagarSumidas(int grupoLocal, List<Despesa> recebidas) {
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

  Future<DespesaLinha?> _porLinha(int idLocal) {
    return (_db.select(
      _db.despesas,
    )..where((d) => d.idLocal.equals(idLocal))).getSingleOrNull();
  }

  Future<Despesa?> _porIdLocal(int idLocal) async {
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

  Despesa _paraModelo(DespesaLinha linha, int? grupoRemoto, String grupoNome) {
    return Despesa(
      id: linha.idRemoto,
      idLocal: linha.idLocal,
      descricao: linha.descricao,
      valor: linha.valor,
      data: linha.data,
      categoria: Categoria.deJson(linha.categoria),
      grupoId: grupoRemoto,
      grupoNome: grupoNome,
      pagoPor: UsuarioResumo(id: linha.pagoPorId, nome: linha.pagoPorNome),
      estadoSync: linha.estadoSync,
    );
  }
}
