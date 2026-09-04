import 'package:flutter/foundation.dart';

import 'package:allypay_app/core/network/api_exception.dart';
import 'package:allypay_app/core/utils/datas.dart';
import 'package:allypay_app/core/utils/identificador.dart';
import 'package:allypay_app/database/repository/grupo_repository.dart';
import 'package:allypay_app/database/repository/pagamento_repository.dart';
import 'package:allypay_app/model/auth/usuario_resumo.dart';
import 'package:allypay_app/model/pagamento/pagamento.dart';
import 'package:allypay_app/model/pagina.dart';
import 'package:allypay_app/model/sync/estado_sync.dart';
import 'package:allypay_app/service/api/pagamento_api.dart';

class PagamentoService {
  const PagamentoService(
    this._pagamentoApi,
    this._pagamentosRepository,
    this._gruposRepository,
  );

  final PagamentoApi _pagamentoApi;
  final PagamentoRepository _pagamentosRepository;
  final GrupoRepository _gruposRepository;

  Future<List<Pagamento>> lerCache(int grupoLocal) =>
      _pagamentosRepository.buscarPagamentosDoGrupo(grupoLocal);

  Future<Pagina<Pagamento>> sincronizar(int grupoLocal, {int page = 0}) async {
    final idRemoto = await _gruposRepository.buscarIdRemotoDoGrupo(grupoLocal);
    if (idRemoto == null) return Pagina.vazia();

    final pagina = await _pagamentoApi.baixarPaginaDePagamentos(
      idRemoto,
      page: page,
    );
    await _pagamentosRepository.salvarPagamentosDaApi(
      grupoLocal,
      pagina.content,
      primeiraPagina: page == 0,
    );
    return pagina;
  }

  /// Todas as páginas: o resumo soma tudo, e meia lista daria saldo errado.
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

  Future<Pagamento> registrar(
    int grupoLocal, {
    required UsuarioResumo pagador,
    required UsuarioResumo recebedor,
    required double valor,
    DateTime? data,
  }) async {
    final idLocal = await _pagamentosRepository.salvarCriacaoDoPagamento(
      grupoLocal: grupoLocal,
      pagador: pagador,
      recebedor: recebedor,
      valor: valor,
      data: data ?? DateTime.now(),
      chaveIdempotencia: Identificador.uuidV4(),
    );

    try {
      final enviado = await enviarPendente(idLocal);
      if (enviado != null) return enviado;
    } on ApiException catch (e) {
      // Sem rede o acerto fica pendente; recusa de conteúdo desfaz o rascunho
      // e devolve o erro ao formulário, que ainda está aberto.
      if (!e.falhaDeRede) {
        await _pagamentosRepository.apagarPagamento(idLocal);
        rethrow;
      }
    }
    // Só chega aqui quando o acerto continuou na fila: aí o disco é a fonte.
    return (await _pagamentosRepository.buscarPagamentoPorIdLocal(idLocal))!;
  }

  Future<void> excluir(int idLocal) async {
    final pagamento = await _pagamentosRepository.buscarPagamentoPorIdLocal(
      idLocal,
    );
    if (pagamento == null) return;

    if (pagamento.id == null) {
      await _pagamentosRepository.apagarPagamento(idLocal);
      return;
    }

    await _pagamentosRepository.marcarPagamentoParaExclusao(idLocal);

    try {
      await enviarPendente(idLocal);
    } on ApiException catch (e) {
      if (!e.falhaDeRede) rethrow;
    }
  }

  Future<Pagamento?> enviarPendente(int idLocal) async {
    final pagamento = await _pagamentosRepository.buscarPagamentoPorIdLocal(
      idLocal,
    );
    if (pagamento == null || !pagamento.pendente) return pagamento;

    // O id do grupo no servidor já veio junto com o acerto.
    final grupoRemoto = pagamento.grupoId;
    // O grupo dele também está na fila: sobe depois que o grupo tiver id.
    if (grupoRemoto == null) return null;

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
          return _pagamentosRepository.marcarPagamentoSincronizado(
            pagamento,
            registrado,
          );

        case EstadoSync.exclusaoPendente:
          await _pagamentoApi.enviarExclusaoDePagamento(
            grupoRemoto,
            pagamento.id!,
          );
          await _pagamentosRepository.apagarPagamento(idLocal);
          return null;

        case EstadoSync.sincronizado:
          return pagamento;
      }
    } on ApiException catch (e) {
      // 404 estornando é sucesso disfarçado: já não existe do outro lado.
      if (pagamento.estadoSync == EstadoSync.exclusaoPendente &&
          e.tipo == TipoFalha.naoEncontrado) {
        await _pagamentosRepository.apagarPagamento(idLocal);
        return null;
      }
      rethrow;
    }
  }

  Future<void> enviarPendentes(int grupoLocal) async {
    for (final pendente
        in await _pagamentosRepository.buscarPagamentosPendentesDoGrupo(
          grupoLocal,
        )) {
      try {
        await enviarPendente(pendente.idLocal!);
      } on ApiException catch (e) {
        // Um item recusado não pode travar a fila inteira.
        debugPrint('Acerto ${pendente.idLocal} não subiu: ${e.message}');
      }
    }
  }
}
