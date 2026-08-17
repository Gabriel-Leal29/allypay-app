import 'package:flutter/foundation.dart';

import 'package:allypay_app/core/network/api_exception.dart';
import 'package:allypay_app/database/repository/resumo_repository.dart';
import 'package:allypay_app/model/grupo/divida.dart';
import 'package:allypay_app/model/grupo/resumo_grupo.dart';

enum ResumoStatus { carregando, pronto, erro }

class ResumoProvider extends ChangeNotifier {
  ResumoProvider(this._repository, this.grupoId);

  final ResumoRepository _repository;
  final int grupoId;

  ResumoStatus _status = ResumoStatus.carregando;
  ResumoGrupo? _resumo;
  List<Divida> _dividas = const [];
  ApiException? _erro;

  ResumoStatus get status => _status;
  ResumoGrupo? get resumo => _resumo;
  List<Divida> get dividas => List.unmodifiable(_dividas);
  ApiException? get erro => _erro;

  bool get semDividas => _dividas.isEmpty;

  Future<void> carregar() async {
    _status = ResumoStatus.carregando;
    _erro = null;
    notifyListeners();

    await _mostrarCache();

    try {
      _aplicar(await _repository.sincronizar(grupoId));
      _status = ResumoStatus.pronto;
      _erro = null;
    } on ApiException catch (e) {
      _guardarSeNaoHaDados(e);
    } on Exception catch (e) {
      _guardarSeNaoHaDados(ApiException.inesperada(e));
    }
    notifyListeners();
  }

  Future<void> atualizar() async {
    try {
      _aplicar(await _repository.sincronizar(grupoId));
      _status = ResumoStatus.pronto;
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

  /// Outra aba mexeu em despesa ou acerto. Não vai à rede: a alteração já está
  /// no banco local, então refazer a conta em cima dele é instantâneo e —
  /// principalmente — funciona offline, que é quando a despesa fica pendente.
  void atualizarEmSegundoPlano() {
    _recalcular().catchError(
      (Object erro) => debugPrint('Resumo não recalculou: $erro'),
    );
  }

  Future<void> _recalcular() async {
    final local = await _repository.lerCache(grupoId);
    if (local == null) return;
    _aplicar(local);
    _status = ResumoStatus.pronto;
    notifyListeners();
  }

  Future<void> _mostrarCache() async {
    try {
      final cache = await _repository.lerCache(grupoId);
      if (cache == null) return;
      _aplicar(cache);
      _status = ResumoStatus.pronto;
      notifyListeners();
    } on Exception catch (e) {
      debugPrint('Resumo local não pôde ser calculado: $e');
    }
  }

  void _aplicar(Fechamento fechamento) {
    _resumo = fechamento.resumo;
    _dividas = fechamento.dividas;
  }

  void _guardarSeNaoHaDados(ApiException erro) {
    if (_resumo != null) return;
    _erro = erro;
    _status = ResumoStatus.erro;
    notifyListeners();
  }
}
