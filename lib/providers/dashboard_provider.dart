import 'package:flutter/foundation.dart';

import 'package:allypay_app/core/network/api_exception.dart';
import 'package:allypay_app/database/repository/dashboard_repository.dart';
import 'package:allypay_app/model/dashboard/dashboard_resumo.dart';

enum DashboardStatus { carregando, pronto, erro }

class DashboardProvider extends ChangeNotifier {
  DashboardProvider(this._repository, this.usuarioId);

  final DashboardRepository _repository;
  final int usuarioId;

  DashboardStatus _status = DashboardStatus.carregando;
  DashboardResumo? _resumo;
  ApiException? _erro;

  DashboardStatus get status => _status;
  DashboardResumo? get resumo => _resumo;

  /// A falha inteira, não só o texto: a tela decide o que oferecer (tentar de
  /// novo, avisar que está offline) a partir do `tipo`.
  ApiException? get erro => _erro;

  Future<void> carregar() async {
    _status = DashboardStatus.carregando;
    _erro = null;
    notifyListeners();

    await _mostrarCache();

    try {
      _resumo = await _repository.sincronizar(usuarioId);
      _status = DashboardStatus.pronto;
      _erro = null;
    } on ApiException catch (e) {
      _guardarSeNaoHaDados(e);
    } on Exception catch (e) {
      _guardarSeNaoHaDados(ApiException.inesperada(e));
    }
    notifyListeners();
  }

  /// Pull-to-refresh: não passa por "carregando" porque o RefreshIndicator já
  /// mostra o progresso e os números atuais continuam na tela.
  Future<void> atualizar() async {
    try {
      _resumo = await _repository.sincronizar(usuarioId);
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

  /// Outra tela mexeu em despesa ou acerto. Não vai à rede: a alteração já foi
  /// gravada no banco local, então basta refazer a conta em cima dele — e a
  /// sincronização completa é cara demais para rodar a cada lançamento.
  void atualizarEmSegundoPlano() {
    _recalcular().catchError(
      (Object erro) => debugPrint('Dashboard não recalculou: $erro'),
    );
  }

  Future<void> _recalcular() async {
    _resumo = await _repository.lerCache(usuarioId);
    _status = DashboardStatus.pronto;
    notifyListeners();
  }

  Future<void> _mostrarCache() async {
    try {
      final cache = await _repository.lerCache(usuarioId);
      // Sem grupo em cache não dá para saber se o usuário não tem grupo ou se
      // é a primeira abertura: seguir "carregando" evita piscar o empty state.
      if (cache.vazio) return;
      _resumo = cache;
      _status = DashboardStatus.pronto;
      notifyListeners();
    } on Exception catch (e) {
      debugPrint('Dashboard local não pôde ser calculado: $e');
    }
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
