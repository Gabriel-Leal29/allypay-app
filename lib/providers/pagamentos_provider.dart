import "package:flutter/foundation.dart";

import "package:allypay_app/core/network/api_exception.dart";
import "package:allypay_app/service/pagamento_service.dart";
import "package:allypay_app/model/auth/usuario_resumo.dart";
import "package:allypay_app/model/pagamento/pagamento.dart";
import "package:allypay_app/model/pagamento/status_pagamento.dart";

enum PagamentosStatus { carregando, pronto, erro }

class PagamentosProvider extends ChangeNotifier {
  PagamentosProvider(this._pagamentoService, this.grupoId, this.pagador);

  final PagamentoService _pagamentoService;
  final int grupoId;

  /// Quem paga é sempre o usuário logado; offline não há servidor para dizer
  /// isso.
  final UsuarioResumo pagador;

  PagamentosStatus _status = PagamentosStatus.carregando;
  final List<Pagamento> _pagamentos = [];
  ApiException? _erro;
  int? _proximaPagina;
  bool _carregandoMais = false;

  PagamentosStatus get status => _status;
  List<Pagamento> get pagamentos => List.unmodifiable(_pagamentos);
  ApiException? get erro => _erro;
  bool get vazio => _pagamentos.isEmpty;
  bool get carregandoMais => _carregandoMais;
  bool get temMais => _proximaPagina != null;

  /// Quantos acertos deste grupo esperam a decisão do usuário
  int aguardandoDecisaoDe(int? usuarioId) => _pagamentos.where((p) => p.podeDecidirRecebimento(usuarioId)).length;

  int get naoContabilizados =>
      _pagamentos.where((p) => p.id != null && p.status == StatusPagamento.aguardandoConfirmacao).length;

  /// Cache primeiro, rede depois — a falha só ocupa a tela sem nada em cache.
  Future<void> carregar() async {
    _status = PagamentosStatus.carregando;
    _erro = null;
    notifyListeners();

    await _lerDoBanco();
    if (_pagamentos.isNotEmpty) {
      notifyListeners();
    }

    try {
      await _sincronizarPrimeiraPagina();
      _status = PagamentosStatus.pronto;
      _erro = null;
    } on ApiException catch (e) {
      _guardarSeNaoHaDados(e);
    } on Exception catch (e) {
      _guardarSeNaoHaDados(ApiException.inesperada(e));
    }
    notifyListeners();
  }

  /// Pull-to-refresh: baixa a lista inteira e a falha sobe para a tela.
  Future<void> atualizar() async {
    try {
      await _sincronizarTudo();
      _status = PagamentosStatus.pronto;
      _erro = null;
      notifyListeners();
    } on ApiException catch (e) {
      _guardarSeNaoHaDados(e);
      rethrow;
    } on Exception catch (e) {
      _guardarSeNaoHaDados(ApiException.inesperada(e));
      rethrow;
    }
  }

  Future<void> carregarMais() async {
    final pagina = _proximaPagina;
    if (pagina == null || _carregandoMais) {
      return;
    }

    _carregandoMais = true;
    notifyListeners();

    try {
      _proximaPagina = (await _pagamentoService.sincronizar(grupoId, page: pagina)).proximaPagina;
      await _lerDoBanco();
    } finally {
      _carregandoMais = false;
      notifyListeners();
    }
  }

  Future<Pagamento> registrar({required UsuarioResumo recebedor, required double valor, DateTime? data}) async {
    final pagamento = await _pagamentoService.registrar(
      grupoId,
      pagador: pagador,
      recebedor: recebedor,
      valor: valor,
      data: data,
    );
    await _lerDoBanco();
    notifyListeners();
    return pagamento;
  }

  Future<void> excluir(Pagamento pagamento) async {
    await _pagamentoService.excluir(pagamento.idLocal!);
    await _lerDoBanco();
    notifyListeners();
  }

  /// Decisão do recebedor. Vale offline: o saldo já abate e a linha fica na
  /// fila; se o servidor recusar depois, o service desfaz.
  Future<void> confirmarPagamento(Pagamento pagamento) => _decidirStatusPagamento(pagamento, confirmou: true);

  Future<void> rejeitarPagamento(Pagamento pagamento) => _decidirStatusPagamento(pagamento, confirmou: false);

  Future<void> _decidirStatusPagamento(Pagamento pagamento, {required bool confirmou}) async {
    final idLocal = pagamento.idLocal;
    if (idLocal == null) {
      return;
    }
    try {
      if (confirmou) {
        await _pagamentoService.confirmar(idLocal);
      } else {
        await _pagamentoService.rejeitar(idLocal);
      }
    } finally {
      // Roda no sucesso e na recusa: em ambos o cache mudou.
      await _lerDoBanco();
      notifyListeners();
    }
  }

  /// Reenvio manual de um acerto que ficou para trás.
  Future<void> reenviar(Pagamento pagamento) async {
    final idLocal = pagamento.idLocal;
    if (idLocal == null) {
      return;
    }
    try {
      await _pagamentoService.enviarPendentePorId(idLocal);
    } finally {
      await _lerDoBanco();
      notifyListeners();
    }
  }

  /// Novidade chegou por push e já está no cache. Não vai à rede.
  void atualizarEmSegundoPlano() {
    _recarregarDoBanco().catchError((Object erro) => debugPrint("Acertos não recarregaram: $erro"));
  }

  Future<void> _recarregarDoBanco() async {
    await _lerDoBanco();
    notifyListeners();
  }

  /// Abrir a aba traz uma página só: ela precisa pintar rápido e o resto vem no
  /// rolar da lista.
  Future<void> _sincronizarPrimeiraPagina() async {
    // Sobe o pendente antes de baixar, senão a lista nova chegaria sem o acerto
    // que o usuário registrou offline.
    await _pagamentoService.enviarPendentes(grupoId);
    _proximaPagina = (await _pagamentoService.sincronizar(grupoId)).proximaPagina;
    await _lerDoBanco();
  }

  /// Atualizar baixa todas as páginas: só com a lista inteira vista o que foi
  /// estornado no servidor sai do cache. Com tudo baixado não sobra o que
  /// carregar.
  Future<void> _sincronizarTudo() async {
    await _pagamentoService.enviarPendentes(grupoId);
    await _pagamentoService.sincronizarTudo(grupoId);
    _proximaPagina = null;
    await _lerDoBanco();
  }

  Future<void> _lerDoBanco() async {
    final cache = await _pagamentoService.lerCache(grupoId);
    _pagamentos
      ..clear()
      ..addAll(cache);

    // Ter o que mostrar vence a falha anterior: um acerto registrado offline
    // tira a tela do estado de erro, mesmo sem a rede ter voltado.
    if (_pagamentos.isNotEmpty) {
      _status = PagamentosStatus.pronto;
      _erro = null;
    }
  }

  void _guardarSeNaoHaDados(ApiException erro) {
    if (_pagamentos.isNotEmpty) {
      return;
    }
    _erro = erro;
    _status = PagamentosStatus.erro;
    notifyListeners();
  }
}
