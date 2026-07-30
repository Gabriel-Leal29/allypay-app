import 'package:flutter/foundation.dart';

import 'package:allypay_app/core/network/api_exception.dart';
import 'package:allypay_app/model/grupo/grupo.dart';
import 'package:allypay_app/service/grupo_service.dart';

enum GrupoDetalheStatus { carregando, pronto, erro }

class GrupoDetalheProvider extends ChangeNotifier {
  GrupoDetalheProvider(this._service, this.grupoId);

  final GrupoService _service;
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

  Future<void> carregar() async {
    _status = GrupoDetalheStatus.carregando;
    _erro = null;
    notifyListeners();

    try {
      _grupo = await _service.buscar(grupoId);
      _status = GrupoDetalheStatus.pronto;
    } on ApiException catch (e) {
      _erro = e;
      _status = GrupoDetalheStatus.erro;
    } on Exception catch (e) {
      _erro = ApiException.inesperada(e);
      _status = GrupoDetalheStatus.erro;
    }
    notifyListeners();
  }

  Future<void> atualizar() async {
    try {
      _grupo = await _service.buscar(grupoId);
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
      _aplicar(() => _service.renomear(grupoId, nomeGrupo));

  Future<void> adicionarParticipante(String email) =>
      _aplicar(() => _service.adicionarParticipante(grupoId, email));

  Future<void> removerParticipante(int usuarioId) =>
      _aplicar(() => _service.removerParticipante(grupoId, usuarioId));

  /// `DELETE` é o único que não devolve grupo: depois dele não há mais tela.
  Future<void> excluir() async {
    _emAcao = true;
    notifyListeners();
    try {
      await _service.excluir(grupoId);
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
