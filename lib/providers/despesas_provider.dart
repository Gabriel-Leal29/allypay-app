import "package:flutter/foundation.dart";

import "package:allypay_app/core/network/api_exception.dart";
import "package:allypay_app/service/despesa_service.dart";
import "package:allypay_app/model/auth/usuario_resumo.dart";
import "package:allypay_app/model/despesa/categoria.dart";
import "package:allypay_app/model/despesa/despesa.dart";

enum DespesasStatus { carregando, pronto, erro }

class DespesasProvider extends ChangeNotifier {
  DespesasProvider(this._despesaService, this.grupoId, this.autor);

  final DespesaService _despesaService;
  final int grupoId;

  /// Sem servidor para preencher o "pago por", o app precisa saber de quem é a
  /// despesa para desenhar a linha.
  final UsuarioResumo autor;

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

  bool get temPendentes => _despesas.any((d) => d.pendente);

  /// Cache primeiro, rede depois — a falha só ocupa a tela sem nada em cache.
  Future<void> carregar() async {
    _status = DespesasStatus.carregando;
    _erro = null;
    notifyListeners();

    await _lerDoBanco();
    if (_despesas.isNotEmpty) {
      notifyListeners();
    }

    try {
      await _sincronizarPrimeiraPagina();
      _status = DespesasStatus.pronto;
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
    if (pagina == null || _carregandoMais) {
      return;
    }

    _carregandoMais = true;
    notifyListeners();

    try {
      _proximaPagina = (await _despesaService.sincronizar(grupoId, page: pagina)).proximaPagina;
      await _lerDoBanco();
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
    final despesa = await _despesaService.criar(
      grupoId,
      autor: autor,
      descricao: descricao,
      valor: valor,
      data: data,
      categoria: categoria,
    );
    await _lerDoBanco();
    notifyListeners();
    return despesa;
  }

  /// Reordena junto: mudar a data de uma despesa muda o lugar dela na lista.
  Future<Despesa> editar(
    Despesa despesa, {
    required String descricao,
    required double valor,
    DateTime? data,
    Categoria? categoria,
  }) async {
    final atualizada = await _despesaService.editar(
      despesa.idLocal!,
      descricao: descricao,
      valor: valor,
      data: data,
      categoria: categoria,
    );
    await _lerDoBanco();
    notifyListeners();
    return atualizada;
  }

  Future<void> excluir(Despesa despesa) async {
    await _despesaService.excluir(despesa.idLocal!);
    await _lerDoBanco();
    notifyListeners();
  }

  /// Reenvio manual de uma despesa que ficou para trás.
  Future<void> reenviar(Despesa despesa) async {
    final idLocal = despesa.idLocal;
    if (idLocal == null) {
      return;
    }
    try {
      await _despesaService.enviarPendentePorId(idLocal);
    } finally {
      await _lerDoBanco();
      notifyListeners();
    }
  }

  /// Novidade chegou por push e já está no cache. Não vai à rede.
  void atualizarEmSegundoPlano() {
    _recarregarDoBanco().catchError((Object erro) => debugPrint("Despesas não recarregaram: $erro"));
  }

  Future<void> _recarregarDoBanco() async {
    await _lerDoBanco();
    notifyListeners();
  }

  /// Abrir a aba traz uma página só: ela precisa pintar rápido e o resto vem no
  /// rolar da lista.
  Future<void> _sincronizarPrimeiraPagina() async {
    // Sobe o que ficou pendente antes de baixar: senão a lista nova chegaria
    // sem a despesa que o usuário lançou offline e ela pareceria perdida.
    await _despesaService.enviarPendentes(grupoId);
    _proximaPagina = (await _despesaService.sincronizar(grupoId)).proximaPagina;
    await _lerDoBanco();
  }

  /// Atualizar baixa todas as páginas: só com a lista inteira vista o que foi
  /// apagado no servidor sai do cache. Com tudo baixado não sobra o que
  /// carregar.
  Future<void> _sincronizarTudo() async {
    await _despesaService.enviarPendentes(grupoId);
    await _despesaService.sincronizarTudo(grupoId);
    _proximaPagina = null;
    await _lerDoBanco();
  }

  Future<void> _lerDoBanco() async {
    final cache = await _despesaService.lerCache(grupoId);
    _despesas
      ..clear()
      ..addAll(cache);

    // Ter o que mostrar vence a falha anterior: uma despesa lançada offline
    // tira a tela do estado de erro, mesmo sem a rede ter voltado.
    if (_despesas.isNotEmpty) {
      _status = DespesasStatus.pronto;
      _erro = null;
    }
  }

  void _guardarSeNaoHaDados(ApiException erro) {
    if (_despesas.isNotEmpty) {
      return;
    }
    _erro = erro;
    _status = DespesasStatus.erro;
    notifyListeners();
  }
}
