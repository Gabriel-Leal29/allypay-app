import "dart:async";

import "package:flutter/foundation.dart";

import "package:allypay_app/database/repository/sincronizacao_repository.dart";

/// Estado global do offline: se a API respondeu da última vez e quantos itens
/// ainda esperam para subir.
class ConexaoProvider extends ChangeNotifier {
  ConexaoProvider(this._sincronizacaoRepository) {
    _inscricao = _sincronizacaoRepository.observarPendentes().listen((quantidade) {
      if (quantidade == _pendentes) {
        return;
      }
      _pendentes = quantidade;
      notifyListeners();
    });
  }

  final SincronizacaoRepository _sincronizacaoRepository;
  StreamSubscription<int>? _inscricao;

  // Otimista: sem requisição nenhuma ainda, não há prova de que está offline.
  bool _apiRespondeu = true;
  int _pendentes = 0;

  bool get offline => !_apiRespondeu;
  int get pendentes => _pendentes;
  bool get temPendentes => _pendentes > 0;

  /// Chamado pelo interceptor a cada requisição que termina.
  void registrar({required bool apiRespondeu}) {
    if (apiRespondeu == _apiRespondeu) {
      return;
    }
    _apiRespondeu = apiRespondeu;
    notifyListeners();
  }

  @override
  void dispose() {
    _inscricao?.cancel();
    super.dispose();
  }
}
