import "package:flutter/foundation.dart";

import "package:allypay_app/core/network/api_exception.dart";
import "package:allypay_app/core/utils/datas.dart";
import "package:allypay_app/core/utils/identificador.dart";
import "package:allypay_app/database/repository/grupo_repository.dart";
import "package:allypay_app/database/repository/pagamento_repository.dart";
import "package:allypay_app/model/auth/usuario_resumo.dart";
import "package:allypay_app/model/pagamento/pagamento.dart";
import "package:allypay_app/model/pagamento/status_pagamento.dart";
import "package:allypay_app/model/pagina.dart";
import "package:allypay_app/model/sync/estado_sync.dart";
import "package:allypay_app/service/api/pagamento_api.dart";

class PagamentoService {
  const PagamentoService(this._pagamentoApi, this._pagamentosRepository, this._gruposRepository);

  final PagamentoApi _pagamentoApi;
  final PagamentoRepository _pagamentosRepository;
  final GrupoRepository _gruposRepository;

  Future<List<Pagamento>> lerCache(int grupoLocal) => _pagamentosRepository.buscarPagamentosDoGrupo(grupoLocal);

  /// Uma página, para a lista que carrega aos poucos.
  Future<Pagina<Pagamento>> sincronizar(int grupoLocal, {int page = 0}) async {
    final idRemoto = await _gruposRepository.buscarIdRemotoDoGrupo(grupoLocal);
    if (idRemoto == null) {
      return Pagina.vazia();
    }

    final noCache = await _pagamentosRepository.buscarIdsRemotosDosPagamentos(grupoLocal);
    final pagina = await _baixarPaginaESalvar(grupoLocal, idRemoto, page);
    // Só quando a lista inteira coube na página dá para saber o que sumiu.
    if (pagina.unica) {
      await _pagamentosRepository.apagarPagamentosSumidos(grupoLocal, noCache.difference(_idsDa(pagina)));
    }
    return pagina;
  }

  /// Todas as páginas: o resumo soma tudo, e meia lista daria saldo errado.
  Future<void> sincronizarTudo(int grupoLocal) async {
    final idRemoto = await _gruposRepository.buscarIdRemotoDoGrupo(grupoLocal);
    if (idRemoto == null) {
      return;
    }

    // Lido antes de baixar: o que entrar no cache durante a sincronização não
    // corre o risco de ser apagado por não estar nas páginas já baixadas.
    final noCache = await _pagamentosRepository.buscarIdsRemotosDosPagamentos(grupoLocal);
    final noServidor = <int>{};
    var page = 0;
    while (page < limiteDePaginas) {
      final pagina = await _baixarPaginaESalvar(grupoLocal, idRemoto, page);
      noServidor.addAll(_idsDa(pagina));

      final proxima = pagina.proximaPagina;
      if (proxima == null) {
        // Só apaga com a lista inteira vista: se cair no meio, nada some.
        await _pagamentosRepository.apagarPagamentosSumidos(grupoLocal, noCache.difference(noServidor));
        return;
      }
      page = proxima;
    }
  }

  Future<Pagamento> registrar(
    int grupoLocal, {
    required UsuarioResumo pagador,
    required UsuarioResumo recebedor,
    required double valor,
    DateTime? data,
  }) async {
    final pagamento = await _pagamentosRepository.salvarCriacaoDoPagamento(
      grupoLocal: grupoLocal,
      pagador: pagador,
      recebedor: recebedor,
      valor: valor,
      data: data ?? DateTime.now(),
      chaveIdempotencia: Identificador.uuidV4(),
    );

    try {
      return (await enviarPendente(pagamento)) ?? pagamento;
    } on ApiException catch (e) {
      // Sem rede o acerto fica pendente; recusa de conteúdo desfaz o rascunho
      // e devolve o erro ao formulário, que ainda está aberto.
      if (!e.falhaDeRede) {
        await _pagamentosRepository.apagarPagamento(pagamento.idLocal!);
        rethrow;
      }
      return pagamento;
    }
  }

  Future<void> excluir(int idLocal) async {
    final pagamento = await _pagamentosRepository.buscarPagamentoPorIdLocal(idLocal);
    if (pagamento == null) {
      return;
    }

    if (pagamento.id == null) {
      await _pagamentosRepository.apagarPagamento(idLocal);
      return;
    }

    final marcado = await _pagamentosRepository.marcarPagamentoParaExclusao(pagamento);

    try {
      await enviarPendente(marcado);
    } on ApiException catch (e) {
      if (!e.falhaDeRede) {
        rethrow;
      }
    }
  }

  Future<Pagamento?> enviarPendente(Pagamento pagamento) async {
    if (!pagamento.pendente) {
      return pagamento;
    }

    // O id do grupo no servidor já veio junto com o acerto.
    final grupoRemoto = pagamento.grupoId;
    // O grupo dele também está na fila: sobe depois que o grupo tiver id.
    if (grupoRemoto == null) {
      return null;
    }

    final idLocal = pagamento.idLocal!;

    try {
      switch (pagamento.estadoSync) {
        // A API não tem edição de acerto: os dois viram POST.
        case EstadoSync.criacaoPendente:
        case EstadoSync.edicaoPendente:
          final registrado = await _pagamentoApi.enviarCriacaoDePagamento(
            grupoRemoto,
            recebedorId: pagamento.recebedor.id,
            valor: pagamento.valor,
            data: Datas.paraEnvio(pagamento.data),
            chaveIdempotencia: pagamento.chaveIdempotencia,
          );
          return _pagamentosRepository.marcarPagamentoSincronizado(pagamento, registrado);

        case EstadoSync.exclusaoPendente:
          await _pagamentoApi.enviarExclusaoDePagamento(grupoRemoto, pagamento.id!);
          await _pagamentosRepository.apagarPagamento(idLocal);
          return null;

        case EstadoSync.confirmacaoPendente:
          final confirmado = await _pagamentoApi.enviarConfirmacaoDePagamento(grupoRemoto, pagamento.id!);
          return _pagamentosRepository.marcarPagamentoSincronizado(pagamento, confirmado);

        case EstadoSync.rejeicaoPendente:
          final rejeitado = await _pagamentoApi.enviarRejeicaoDePagamento(grupoRemoto, pagamento.id!);
          return _pagamentosRepository.marcarPagamentoSincronizado(pagamento, rejeitado);

        case EstadoSync.sincronizado:
          return pagamento;
      }
    } on ApiException catch (e) {
      // 404 estornando é sucesso disfarçado: já não existe do outro lado.
      if (pagamento.estadoSync == EstadoSync.exclusaoPendente && e.tipo == TipoFalha.naoEncontrado) {
        await _pagamentosRepository.apagarPagamento(idLocal);
        return null;
      }
      return _resolverDecisaoRecusada(pagamento, e);
    }
  }

  Future<Pagamento?> _resolverDecisaoRecusada(Pagamento pagamento, ApiException erro) async {
    final decidindo =
        pagamento.estadoSync == EstadoSync.confirmacaoPendente || pagamento.estadoSync == EstadoSync.rejeicaoPendente;
    if (!decidindo || erro.falhaDeRede) {
      throw erro;
    }

    if (erro.tipo == TipoFalha.naoEncontrado) {
      await _pagamentosRepository.apagarPagamento(pagamento.idLocal!);
      return null;
    }

    // Volta para o único status de onde se decide; o próximo sync traz a
    // verdade do servidor por cima.
    await _pagamentosRepository.salvarStatusDoPagamento(pagamento, StatusPagamento.aguardandoConfirmacao);
    throw erro;
  }

  Future<Pagamento> confirmar(int idLocal) => _decidir(idLocal, confirmou: true);

  Future<Pagamento> rejeitar(int idLocal) => _decidir(idLocal, confirmou: false);

  Future<Pagamento> _decidir(int idLocal, {required bool confirmou}) async {
    final atual = await _pagamentosRepository.buscarPagamentoPorIdLocal(idLocal);
    if (atual == null) {
      throw ApiException.inesperada(StateError("Acerto nao esta no cache do aparelho."));
    }

    final decidido = await _pagamentosRepository.salvarDecisaoDoPagamento(atual, confirmou: confirmou);

    try {
      return (await enviarPendente(decidido)) ?? decidido;
    } on ApiException catch (e) {
      // Sem rede a decisão fica na fila e já vale no saldo; recusa do servidor
      // já foi desfeita no `_resolverDecisaoRecusada`.
      if (!e.falhaDeRede) {
        rethrow;
      }
      return decidido;
    }
  }

  Future<Pagamento?> enviarPendentePorId(int idLocal) async {
    final pagamento = await _pagamentosRepository.buscarPagamentoPorIdLocal(idLocal);
    if (pagamento == null) {
      return null;
    }
    return enviarPendente(pagamento);
  }

  Future<void> enviarPendentes(int grupoLocal) async {
    for (final pendente in await _pagamentosRepository.buscarPagamentosPendentesDoGrupo(grupoLocal)) {
      try {
        await enviarPendente(pendente);
      } on ApiException catch (e) {
        // Um item recusado não pode travar a fila inteira.
        debugPrint("Acerto ${pendente.idLocal} não subiu: ${e.message}");
      }
    }
  }

  Future<Pagina<Pagamento>> _baixarPaginaESalvar(int grupoLocal, int grupoRemoto, int page) async {
    final pagina = await _pagamentoApi.baixarPaginaDePagamentos(grupoRemoto, page: page);
    await _pagamentosRepository.salvarPagamentosDaApi(grupoLocal, pagina.content);
    return pagina;
  }

  Set<int> _idsDa(Pagina<Pagamento> pagina) => {for (final pagamento in pagina.content) pagamento.id!};
}
