import 'package:flutter/foundation.dart';

import 'package:allypay_app/core/network/api_exception.dart';
import 'package:allypay_app/core/utils/datas.dart';
import 'package:allypay_app/core/utils/identificador.dart';
import 'package:allypay_app/database/repository/despesa_repository.dart';
import 'package:allypay_app/database/repository/grupo_repository.dart';
import 'package:allypay_app/model/auth/usuario_resumo.dart';
import 'package:allypay_app/model/despesa/categoria.dart';
import 'package:allypay_app/model/despesa/despesa.dart';
import 'package:allypay_app/model/pagina.dart';
import 'package:allypay_app/model/sync/estado_sync.dart';
import 'package:allypay_app/service/api/despesa_api.dart';

class DespesaService {
  const DespesaService(this._despesaApi, this._despesasRepository, this._gruposRepository);

  final DespesaApi _despesaApi;
  final DespesaRepository _despesasRepository;
  final GrupoRepository _gruposRepository;

  Future<List<Despesa>> lerCache(int grupoLocal) => _despesasRepository.buscarDespesasDoGrupo(grupoLocal);

  Future<Pagina<Despesa>> sincronizar(int grupoLocal, {int page = 0}) async {
    final idRemoto = await _gruposRepository.buscarIdRemotoDoGrupo(grupoLocal);
    if (idRemoto == null) {
      return Pagina.vazia();
    }

    final pagina = await _despesaApi.baixarPaginaDeDespesas(idRemoto, page: page);
    await _despesasRepository.salvarDespesasDaApi(grupoLocal, pagina.content, primeiraPagina: page == 0);
    return pagina;
  }

  /// Todas as páginas: o resumo soma tudo, e meia lista daria saldo errado.
  Future<void> sincronizarTudo(int grupoLocal) async {
    var pagina = 0;
    while (pagina < 50) {
      final proxima = (await sincronizar(grupoLocal, page: pagina)).proximaPagina;
      if (proxima == null) {
        return;
      }
      pagina = proxima;
    }
  }

  Future<Despesa> criar(
    int grupoLocal, {
    required UsuarioResumo autor,
    required String descricao,
    required double valor,
    DateTime? data,
    Categoria? categoria,
  }) async {
    final membros = await _gruposRepository.buscarIdsDosParticipantesDoGrupo(grupoLocal);

    final despesa = await _despesasRepository.salvarCriacaoDaDespesa(
      grupoLocal: grupoLocal,
      autor: autor,
      descricao: descricao,
      valor: valor,
      data: data ?? DateTime.now(),
      categoria: categoria,
      chaveIdempotencia: Identificador.uuidV4(),
      participantesIds: {...membros, autor.id}.toList(),
    );

    try {
      return (await enviarPendente(despesa)) ?? despesa;
    } on ApiException catch (e) {
      // Sem rede a despesa fica pendente; recusa de conteúdo desfaz o rascunho
      // e devolve o erro ao formulário, que ainda está aberto.
      if (!e.falhaDeRede) {
        await _despesasRepository.apagarDespesa(despesa.idLocal!);
        rethrow;
      }
      return despesa;
    }
  }

  Future<Despesa> editar(
    int idLocal, {
    required String descricao,
    required double valor,
    DateTime? data,
    Categoria? categoria,
  }) async {
    final atual = await _despesasRepository.buscarDespesaPorIdLocal(idLocal);
    if (atual == null) {
      throw ApiException.inesperada(StateError('Despesa nao esta no cache do aparelho.'));
    }

    final atualizada = await _despesasRepository.salvarEdicaoDaDespesa(
      atual,
      descricao: descricao,
      valor: valor,
      data: data ?? atual.data,
      categoria: categoria,
      // Editar algo que nem existe no servidor continua sendo uma criação.
      estado: atual.estadoSync == EstadoSync.criacaoPendente ? EstadoSync.criacaoPendente : EstadoSync.edicaoPendente,
    );

    try {
      return (await enviarPendente(atualizada)) ?? atualizada;
    } on ApiException catch (e) {
      // Aqui a recusa não desfaz nada: a despesa já existia, e o valor novo
      // fica pendente para o usuário corrigir.
      if (!e.falhaDeRede) {
        rethrow;
      }
      return atualizada;
    }
  }

  Future<void> excluir(int idLocal) async {
    final despesa = await _despesasRepository.buscarDespesaPorIdLocal(idLocal);
    if (despesa == null) {
      return;
    }

    if (despesa.id == null) {
      await _despesasRepository.apagarDespesa(idLocal);
      return;
    }

    final marcada = await _despesasRepository.marcarDespesaParaExclusao(despesa);

    try {
      await enviarPendente(marcada);
    } on ApiException catch (e) {
      if (!e.falhaDeRede) {
        rethrow;
      }
    }
  }

  Future<Despesa?> enviarPendente(Despesa despesa) async {
    if (!despesa.pendente) {
      return despesa;
    }

    // O id do grupo no servidor já veio junto com a despesa.
    final grupoRemoto = despesa.grupoId;
    // O grupo dela também está na fila: sobe depois que o grupo tiver id.
    if (grupoRemoto == null) {
      return null;
    }

    final idLocal = despesa.idLocal!;

    try {
      switch (despesa.estadoSync) {
        case EstadoSync.criacaoPendente:
          final criada = await _despesaApi.enviarCriacaoDeDespesa(
            grupoRemoto,
            descricao: despesa.descricao,
            valor: despesa.valor,
            data: Datas.paraEnvio(despesa.data),
            categoria: despesa.categoria,
            chaveIdempotencia: despesa.chaveIdempotencia,
          );
          return _despesasRepository.marcarDespesaSincronizada(despesa, criada);

        case EstadoSync.edicaoPendente:
          final editada = await _despesaApi.enviarEdicaoDeDespesa(
            grupoRemoto,
            despesa.id!,
            descricao: despesa.descricao,
            valor: despesa.valor,
            data: Datas.paraEnvio(despesa.data),
            categoria: despesa.categoria,
          );
          return _despesasRepository.marcarDespesaSincronizada(despesa, editada);

        case EstadoSync.exclusaoPendente:
          await _despesaApi.enviarExclusaoDeDespesa(grupoRemoto, despesa.id!);
          await _despesasRepository.apagarDespesa(idLocal);
          return null;

        // Confirmação e rejeição são estados só de pagamento; despesa nunca
        // entra neles, e se entrasse não haveria o que enviar.
        case EstadoSync.confirmacaoPendente:
        case EstadoSync.rejeicaoPendente:
        case EstadoSync.sincronizado:
          return despesa;
      }
    } on ApiException catch (e) {
      // 404 numa exclusão é sucesso disfarçado: alguém já apagou lá.
      if (despesa.estadoSync == EstadoSync.exclusaoPendente && e.tipo == TipoFalha.naoEncontrado) {
        await _despesasRepository.apagarDespesa(idLocal);
        return null;
      }
      rethrow;
    }
  }

  Future<Despesa?> enviarPendentePorId(int idLocal) async {
    final despesa = await _despesasRepository.buscarDespesaPorIdLocal(idLocal);
    if (despesa == null) {
      return null;
    }
    return enviarPendente(despesa);
  }

  Future<void> enviarPendentes(int grupoLocal) async {
    for (final pendente in await _despesasRepository.buscarDespesasPendentesDoGrupo(grupoLocal)) {
      try {
        await enviarPendente(pendente);
      } on ApiException catch (e) {
        // Um item recusado não pode travar a fila inteira.
        debugPrint('Despesa ${pendente.idLocal} não subiu: ${e.message}');
      }
    }
  }
}
