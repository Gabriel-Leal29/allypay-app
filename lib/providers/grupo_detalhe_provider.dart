import 'package:flutter/foundation.dart';

import 'package:allypay_app/core/network/api_exception.dart';
import 'package:allypay_app/database/repository/grupo_repository.dart';
import 'package:allypay_app/model/grupo/grupo.dart';

enum GrupoDetalheStatus { carregando, pronto, erro }

class GrupoDetalheProvider extends ChangeNotifier {
  GrupoDetalheProvider(this._repository, this.grupoId);

  final GrupoRepository _repository;
  final int grupoId;

  GrupoDetalheStatus _status = GrupoDetalheStatus.carregando;
  Grupo? _grupo;
  ApiException? _erro;
  bool _emAcao = false;

  GrupoDetalheStatus get status => _status;
  Grupo? get grupo => _grupo;
  ApiException? get erro => _erro;

  /// Uma escrita está em andamento (renomear, participantes, excluir) — a tela
  /// desabilita os botões para não disparar duas vezes.
  bool get emAcao => _emAcao;

  /// Cache primeiro: sem isso, a tela inteira (e as abas com dado em cache)
  /// morre no erro de rede.
  Future<void> carregar() async {
    _status = GrupoDetalheStatus.carregando;
    _erro = null;
    notifyListeners();

    await _mostrarCache();

    try {
      _grupo = await _repository.buscar(grupoId);
      _status = GrupoDetalheStatus.pronto;
      _erro = null;
    } on ApiException catch (e) {
      _guardarSeNaoHaDados(e);
    } on Exception catch (e) {
      _guardarSeNaoHaDados(ApiException.inesperada(e));
    }
    notifyListeners();
  }

  Future<void> _mostrarCache() async {
    try {
      final cache = await _repository.lerCacheDeUm(grupoId);
      if (cache == null) return;
      _grupo = cache;
      _status = GrupoDetalheStatus.pronto;
      notifyListeners();
    } on Exception catch (e) {
      debugPrint('Cache do grupo não pôde ser lido: $e');
    }
  }

  Future<void> atualizar() async {
    try {
      _grupo = await _repository.buscar(grupoId);
      _status = GrupoDetalheStatus.pronto;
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

  Future<void> renomear(String nomeGrupo) =>
      _aplicar(() => _repository.renomear(grupoId, nomeGrupo));

  Future<void> adicionarParticipante(String email) =>
      _aplicar(() => _repository.adicionarParticipante(grupoId, email));

  Future<void> removerParticipante(int usuarioId) =>
      _aplicar(() => _repository.removerParticipante(grupoId, usuarioId));

  /// `DELETE` é o único que não devolve grupo: depois dele não há mais tela.
  Future<void> excluir() async {
    _emAcao = true;
    notifyListeners();
    try {
      await _repository.excluir(grupoId);
    } finally {
      _emAcao = false;
      notifyListeners();
    }
  }

  /// Renomear e mexer em participante devolvem o grupo **já atualizado** —
  /// basta trocar o que está em memória, sem um GET depois.
  Future<void> _aplicar(Future<Grupo> Function() acao) async {
    _emAcao = true;
    notifyListeners();
    try {
      _grupo = await acao();
    } finally {
      _emAcao = false;
      notifyListeners();
    }
  }

  void _guardarSeNaoHaDados(ApiException erro) {
    if (_grupo != null) return;
    _erro = erro;
    _status = GrupoDetalheStatus.erro;
    notifyListeners();
  }
}
