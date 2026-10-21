import "package:flutter/foundation.dart";

import "package:allypay_app/core/network/api_exception.dart";
import "package:allypay_app/core/utils/datas.dart";
import "package:allypay_app/service/lembrete_service.dart";
import "package:allypay_app/service/resumo_service.dart";
import "package:allypay_app/model/grupo/divida.dart";
import "package:allypay_app/model/grupo/resumo_grupo.dart";

enum ResumoStatus { carregando, pronto, erro }

class ResumoProvider extends ChangeNotifier {
  ResumoProvider(this._resumoService, this._lembreteService, this.grupoId);

  final ResumoService _resumoService;
  final LembreteService _lembreteService;
  final int grupoId;

  ResumoStatus _status = ResumoStatus.carregando;
  ResumoGrupo? _resumo;
  List<Divida> _dividas = const [];
  ApiException? _erro;

  /// Devedor → quando foi lembrado pela última vez, e quem está sendo lembrado
  /// agora.
  Map<int, DateTime> _lembretes = const {};
  int? _lembrando;

  ResumoStatus get status => _status;
  ResumoGrupo? get resumo => _resumo;
  List<Divida> get dividas => List.unmodifiable(_dividas);
  ApiException? get erro => _erro;

  bool jaLembrouHoje(int devedorId) {
    final ultimo = _lembretes[devedorId];
    return ultimo != null && Datas.ehHoje(ultimo);
  }

  bool estaLembrando(int devedorId) => _lembrando == devedorId;

  /// Erro sobe para a tela: foi o usuário que pediu. O "já lembrou hoje" vem do
  /// servidor como 429, com a mensagem pronta.
  Future<void> lembrar(int devedorId) async {
    _lembrando = devedorId;
    notifyListeners();

    try {
      await _lembreteService.lembrar(grupoId, devedorId);
    } finally {
      _lembrando = null;
      await _lerLembretes();
      notifyListeners();
    }
  }

  Future<void> _lerLembretes() async {
    try {
      _lembretes = await _lembreteService.lerCacheDeLembretes(grupoId);
    } on Exception catch (e) {
      debugPrint("Lembretes não puderam ser lidos: $e");
    }
  }

  Future<void> carregar() async {
    _status = ResumoStatus.carregando;
    _erro = null;
    notifyListeners();

    await _lerLembretes();
    await _mostrarCache();

    try {
      _aplicar(await _resumoService.sincronizar(grupoId));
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
      _aplicar(await _resumoService.sincronizar(grupoId));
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
    _recalcular().catchError((Object erro) => debugPrint("Resumo não recalculou: $erro"));
  }

  Future<void> _recalcular() async {
    final local = await _resumoService.lerCache(grupoId);
    if (local == null) {
      return;
    }
    _aplicar(local);
    _status = ResumoStatus.pronto;
    notifyListeners();
  }

  Future<void> _mostrarCache() async {
    try {
      final cache = await _resumoService.lerCache(grupoId);
      if (cache == null) {
        return;
      }
      _aplicar(cache);
      _status = ResumoStatus.pronto;
      notifyListeners();
    } on Exception catch (e) {
      debugPrint("Resumo local não pôde ser calculado: $e");
    }
  }

  void _aplicar(Fechamento fechamento) {
    _resumo = fechamento.resumo;
    _dividas = fechamento.dividas;
  }

  void _guardarSeNaoHaDados(ApiException erro) {
    if (_resumo != null) {
      return;
    }
    _erro = erro;
    _status = ResumoStatus.erro;
    notifyListeners();
  }
}
