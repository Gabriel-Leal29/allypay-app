import 'package:flutter/foundation.dart';

import 'package:allypay_app/core/network/api_exception.dart';
import 'package:allypay_app/model/dashboard/dashboard_resumo.dart';
import 'package:allypay_app/service/dashboard_service.dart';

enum DashboardStatus { carregando, pronto, erro }

class DashboardProvider extends ChangeNotifier {
  DashboardProvider(this._service);

  final DashboardService _service;

  DashboardStatus _status = DashboardStatus.carregando;
  DashboardResumo? _resumo;
  ApiException? _erro;

  DashboardStatus get status => _status;
  DashboardResumo? get resumo => _resumo;

  /// A falha inteira, não só o texto: a tela decide o que oferecer (tentar de
  /// novo, avisar que está offline) a partir do `tipo`.
  ApiException? get erro => _erro;

  /// Primeira carga. Aqui a falha **não** é lançada: "não carregou" é um estado
  /// desta tela, e é assim que ela se desenha.
  Future<void> carregar() async {
    _status = DashboardStatus.carregando;
    _erro = null;
    notifyListeners();

    try {
      _resumo = await _service.carregar();
      _status = DashboardStatus.pronto;
    } on ApiException catch (e) {
      _erro = e;
      _status = DashboardStatus.erro;
    } on Exception catch (e) {
      // Não veio da API. Sem este bloco a tela ficaria presa em "carregando".
      _erro = ApiException.inesperada(e);
      _status = DashboardStatus.erro;
    }
    notifyListeners();
  }

  /// Pull-to-refresh: não passa por "carregando" porque o RefreshIndicator já
  /// mostra o progresso e os números atuais continuam na tela. A falha sobe —
  /// foi uma ação do usuário, quem avisa é a tela.
  Future<void> atualizar() async {
    try {
      _resumo = await _service.carregar();
      _status = DashboardStatus.pronto;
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

  /// Recarrega sem bloquear quem chamou — para quando **outra** tela alterou
  /// algo que muda os números do Início (criou um grupo, saiu de um). Falha
  /// aqui não vira aviso: o usuário está em outra tela e o pull-to-refresh do
  /// Início resolve.
  void atualizarEmSegundoPlano() {
    atualizar().catchError(
      (Object erro) => debugPrint('Dashboard não recarregou: $erro'),
    );
  }

  // Sem nada na tela (refresh depois de uma carga que falhou), o erro volta a
  // ocupar a tela inteira; com dados, quem avisa é a tela que chamou.
  void _guardarSeNaoHaDados(ApiException erro) {
    if (_resumo != null) return;
    _erro = erro;
    _status = DashboardStatus.erro;
    notifyListeners();
  }
}
