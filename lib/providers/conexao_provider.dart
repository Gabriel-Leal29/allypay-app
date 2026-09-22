import "dart:async";

import "package:flutter/foundation.dart";

import "package:allypay_app/database/repository/sincronizacao_repository.dart";

/// Estado global do offline: se a API respondeu da última vez e quantos itens
/// ainda esperam para subir.
class ConexaoProvider extends ChangeNotifier {
  ConexaoProvider(this._sincronizacaoRepository);

  final SincronizacaoRepository _sincronizacaoRepository;
  StreamSubscription<int>? _inscricao;
  int? _observando;

  /// A fila é por conta, e o provider nasce antes do login — então a raiz de
  /// composição avisa quem entrou (e passa `null` quando a sessão acaba).
  void observarPendentesDe(int? usuarioId) {
    if (usuarioId == _observando) {
      return;
    }

    _observando = usuarioId;
    _inscricao?.cancel();
    _inscricao = null;
    _definirPendentes(0);

    if (usuarioId == null) {
      return;
    }
    _inscricao = _sincronizacaoRepository.observarPendentes(usuarioId).listen(_definirPendentes);
  }

  void _definirPendentes(int quantidade) {
    if (quantidade == _pendentes) {
      return;
    }
    _pendentes = quantidade;
    notifyListeners();
  }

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
