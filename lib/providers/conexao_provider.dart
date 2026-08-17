import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:allypay_app/database/repository/sincronizacao_repository.dart';

/// Estado global do offline: se o servidor respondeu da última vez e quantos
/// itens ainda esperam para subir.
class ConexaoProvider extends ChangeNotifier {
  ConexaoProvider(this._repository) {
    _inscricao = _repository.observarPendentes().listen((quantidade) {
      if (quantidade == _pendentes) return;
      _pendentes = quantidade;
      notifyListeners();
    });
  }

  final SincronizacaoRepository _repository;
  StreamSubscription<int>? _inscricao;

  // Começa otimista: enquanto nenhuma requisição falhou, não há motivo para
  // avisar que está offline.
  bool _alcancavel = true;
  int _pendentes = 0;

  bool get offline => !_alcancavel;
  int get pendentes => _pendentes;
  bool get temPendentes => _pendentes > 0;

  /// Chamado pelo interceptor a cada requisição que termina.
  void registrar({required bool alcancavel}) {
    if (alcancavel == _alcancavel) return;
    _alcancavel = alcancavel;
    notifyListeners();
  }

  @override
  void dispose() {
    _inscricao?.cancel();
    super.dispose();
  }
}
