import "dart:async";

import "package:flutter/foundation.dart";

import "package:allypay_app/database/repository/sincronizacao_repository.dart";

class ConfirmacoesProvider extends ChangeNotifier {
  ConfirmacoesProvider(this._sincronizacaoRepository, this.usuarioId) {
    _inscricao = _sincronizacaoRepository.observarAguardandoMinhaConfirmacao(usuarioId).listen((quantidade) {
      if (quantidade == _aguardando) {
        return;
      }
      _aguardando = quantidade;
      notifyListeners();
    });
  }

  final SincronizacaoRepository _sincronizacaoRepository;
  final int usuarioId;

  StreamSubscription<int>? _inscricao;
  int _aguardando = 0;

  int get aguardando => _aguardando;
  bool get temAguardando => _aguardando > 0;

  @override
  void dispose() {
    _inscricao?.cancel();
    super.dispose();
  }
}
