import 'package:flutter/foundation.dart';

import 'package:allypay_app/core/network/api_exception.dart';
import 'package:allypay_app/model/despesa/categoria.dart';
import 'package:allypay_app/model/despesa/despesa.dart';
import 'package:allypay_app/model/pagina.dart';
import 'package:allypay_app/service/despesa_service.dart';

enum DespesasStatus { carregando, pronto, erro }

class DespesasProvider extends ChangeNotifier {
  DespesasProvider(this._service, this.grupoId);

  final DespesaService _service;
  final int grupoId;

  DespesasStatus _status = DespesasStatus.carregando;
  final List<Despesa> _despesas = [];
  ApiException? _erro;
  int? _proximaPagina;
  bool _carregandoMais = false;

  DespesasStatus get status => _status;
  List<Despesa> get despesas => List.unmodifiable(_despesas);
  ApiException? get erro => _erro;
  bool get vazio => _despesas.isEmpty;
  bool get carregandoMais => _carregandoMais;
  bool get temMais => _proximaPagina != null;

  Future<void> carregar() async {
    _status = DespesasStatus.carregando;
    _erro = null;
    notifyListeners();

    try {
      _substituirPor(await _service.listar(grupoId));
      _status = DespesasStatus.pronto;
    } on ApiException catch (e) {
      _erro = e;
      _status = DespesasStatus.erro;
    } on Exception catch (e) {
      _erro = ApiException.inesperada(e);
      _status = DespesasStatus.erro;
    }
    notifyListeners();
  }

  Future<void> atualizar() async {
    try {
      _substituirPor(await _service.listar(grupoId));
      _status = DespesasStatus.pronto;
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
      _despesas.addAll(nova.content);
      _proximaPagina = nova.proximaPagina;
    } finally {
      _carregandoMais = false;
      notifyListeners();
    }
  }

  Future<Despesa> criar({
    required String descricao,
    required double valor,
    DateTime? data,
    Categoria? categoria,
  }) async {
    final despesa = await _service.criar(
      grupoId,
      descricao: descricao,
      valor: valor,
      data: data,
      categoria: categoria,
    );
    _despesas
      ..add(despesa)
      ..sort(_maisRecentePrimeiro);
    notifyListeners();
    return despesa;
  }

  /// Reordena junto: mudar a data de uma despesa muda o lugar dela na lista.
  Future<Despesa> editar(
    int despesaId, {
    required String descricao,
    required double valor,
    DateTime? data,
    Categoria? categoria,
  }) async {
    final atualizada = await _service.editar(
      grupoId,
      despesaId,
      descricao: descricao,
      valor: valor,
      data: data,
      categoria: categoria,
    );

    final indice = _despesas.indexWhere((d) => d.id == despesaId);
    if (indice != -1) {
      _despesas[indice] = atualizada;
      _despesas.sort(_maisRecentePrimeiro);
      notifyListeners();
    }
    return atualizada;
  }

  Future<void> excluir(int despesaId) async {
    await _service.excluir(grupoId, despesaId);
    _despesas.removeWhere((d) => d.id == despesaId);
    notifyListeners();
  }

  void _substituirPor(Pagina<Despesa> pagina) {
    _despesas
      ..clear()
      ..addAll(pagina.content);
    _proximaPagina = pagina.proximaPagina;
  }

  // Mesma ordem da API (`data,id` desc), para o item novo cair no lugar certo.
  int _maisRecentePrimeiro(Despesa a, Despesa b) {
    final porData = b.data.compareTo(a.data);
    return porData != 0 ? porData : b.id.compareTo(a.id);
  }

  void _guardarSeNaoHaDados(ApiException erro) {
    if (_despesas.isNotEmpty) return;
    _erro = erro;
    _status = DespesasStatus.erro;
    notifyListeners();
  }
}
