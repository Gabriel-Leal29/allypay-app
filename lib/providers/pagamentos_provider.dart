import 'package:flutter/foundation.dart';

import 'package:allypay_app/core/network/api_exception.dart';
import 'package:allypay_app/model/pagamento/pagamento.dart';
import 'package:allypay_app/model/pagina.dart';
import 'package:allypay_app/service/pagamento_service.dart';

enum PagamentosStatus { carregando, pronto, erro }

class PagamentosProvider extends ChangeNotifier {
  PagamentosProvider(this._service, this.grupoId);

  final PagamentoService _service;
  final int grupoId;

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

  Future<void> carregar() async {
    _status = PagamentosStatus.carregando;
    _erro = null;
    notifyListeners();

    try {
      _substituirPor(await _service.listar(grupoId));
      _status = PagamentosStatus.pronto;
    } on ApiException catch (e) {
      _erro = e;
      _status = PagamentosStatus.erro;
    } on Exception catch (e) {
      _erro = ApiException.inesperada(e);
      _status = PagamentosStatus.erro;
    }
    notifyListeners();
  }

  Future<void> atualizar() async {
    try {
      _substituirPor(await _service.listar(grupoId));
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
    if (pagina == null || _carregandoMais) return;

    _carregandoMais = true;
    notifyListeners();

    try {
      final nova = await _service.listar(grupoId, page: pagina);
      _pagamentos.addAll(nova.content);
      _proximaPagina = nova.proximaPagina;
    } finally {
      _carregandoMais = false;
      notifyListeners();
    }
  }

  Future<Pagamento> registrar({
    required int recebedorId,
    required double valor,
    DateTime? data,
  }) async {
    final pagamento = await _service.registrar(
      grupoId,
      recebedorId: recebedorId,
      valor: valor,
      data: data,
    );
    _pagamentos
      ..add(pagamento)
      ..sort(_maisRecentePrimeiro);
    notifyListeners();
    return pagamento;
  }

  Future<void> excluir(int pagamentoId) async {
    await _service.excluir(grupoId, pagamentoId);
    _pagamentos.removeWhere((p) => p.id == pagamentoId);
    notifyListeners();
  }

  void _substituirPor(Pagina<Pagamento> pagina) {
    _pagamentos
      ..clear()
      ..addAll(pagina.content);
    _proximaPagina = pagina.proximaPagina;
  }

  // Mesma ordem da API (`data,id` desc), para o acerto novo cair no lugar.
  int _maisRecentePrimeiro(Pagamento a, Pagamento b) {
    final porData = b.data.compareTo(a.data);
    return porData != 0 ? porData : b.id.compareTo(a.id);
  }

  void _guardarSeNaoHaDados(ApiException erro) {
    if (_pagamentos.isNotEmpty) return;
    _erro = erro;
    _status = PagamentosStatus.erro;
    notifyListeners();
  }
}
