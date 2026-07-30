import 'package:flutter/foundation.dart';

import 'package:allypay_app/core/network/api_exception.dart';
import 'package:allypay_app/model/grupo/grupo.dart';
import 'package:allypay_app/model/pagina.dart';
import 'package:allypay_app/service/grupo_service.dart';

enum GruposStatus { carregando, pronto, erro }

class GruposProvider extends ChangeNotifier {
  GruposProvider(this._service);

  final GrupoService _service;

  GruposStatus _status = GruposStatus.carregando;
  final List<Grupo> _grupos = [];
  ApiException? _erro;
  int? _proximaPagina;
  bool _carregandoMais = false;

  GruposStatus get status => _status;
  List<Grupo> get grupos => List.unmodifiable(_grupos);
  ApiException? get erro => _erro;
  bool get vazio => _grupos.isEmpty;
  bool get carregandoMais => _carregandoMais;
  bool get temMais => _proximaPagina != null;

  /// Primeira página. A falha vira estado — é assim que a tela se desenha.
  Future<void> carregar() async {
    _status = GruposStatus.carregando;
    _erro = null;
    notifyListeners();

    try {
      _substituirPor(await _service.listar());
      _status = GruposStatus.pronto;
    } on ApiException catch (e) {
      _erro = e;
      _status = GruposStatus.erro;
    } on Exception catch (e) {
      _erro = ApiException.inesperada(e);
      _status = GruposStatus.erro;
    }
    notifyListeners();
  }

  /// Pull-to-refresh: volta para a primeira página e a falha sobe para a tela.
  Future<void> atualizar() async {
    try {
      _substituirPor(await _service.listar());
      _status = GruposStatus.pronto;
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

  /// Próxima página, somando à lista atual. A falha sobe: os grupos já
  /// carregados continuam na tela, só o "carregar mais" que não funcionou.
  Future<void> carregarMais() async {
    final pagina = _proximaPagina;
    if (pagina == null || _carregandoMais) return;

    _carregandoMais = true;
    notifyListeners();

    try {
      final nova = await _service.listar(page: pagina);
      _grupos.addAll(nova.content);
      _proximaPagina = nova.proximaPagina;
    } finally {
      _carregandoMais = false;
      notifyListeners();
    }
  }

  /// O `POST` devolve o grupo pronto, então ele entra direto na lista — sem uma
  /// segunda ida à rede só para descobrir o que acabamos de criar.
  Future<Grupo> criar(String nomeGrupo) async {
    final grupo = await _service.criar(nomeGrupo);
    _grupos
      ..add(grupo)
      ..sort(_porNome);
    notifyListeners();
    return grupo;
  }

  /// Reflete na lista o que a tela de detalhe alterou (nome, participantes),
  /// sem recarregar a página inteira.
  void substituir(Grupo grupo) {
    final indice = _grupos.indexWhere((g) => g.id == grupo.id);
    if (indice == -1) return;
    _grupos[indice] = grupo;
    _grupos.sort(_porNome);
    notifyListeners();
  }

  /// Grupo excluído, ou do qual o usuário saiu — some da lista sem ir à rede.
  void remover(int grupoId) {
    _grupos.removeWhere((g) => g.id == grupoId);
    notifyListeners();
  }

  void _substituirPor(Pagina<Grupo> pagina) {
    _grupos
      ..clear()
      ..addAll(pagina.content);
    _proximaPagina = pagina.proximaPagina;
  }

  // Mesma ordenação da API, para o grupo novo cair no lugar certo da lista.
  int _porNome(Grupo a, Grupo b) =>
      a.nomeGrupo.toLowerCase().compareTo(b.nomeGrupo.toLowerCase());

  void _guardarSeNaoHaDados(ApiException erro) {
    if (_grupos.isNotEmpty) return;
    _erro = erro;
    _status = GruposStatus.erro;
    notifyListeners();
  }
}
