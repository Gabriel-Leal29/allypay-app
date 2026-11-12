import "package:flutter/foundation.dart";

import "package:allypay_app/core/network/api_exception.dart";
import "package:allypay_app/model/convite/convite.dart";
import "package:allypay_app/service/convite_service.dart";

enum ConvitesStatus { carregando, pronto, erro }

/// Convites que o usuário recebeu e ainda não respondeu.
///
/// Vive na casca junto com os providers das abas, porque a lista de grupos
/// precisa saber que há convite esperando — o push pode não ter chegado.
class ConvitesProvider extends ChangeNotifier {
  ConvitesProvider(this._conviteService);

  final ConviteService _conviteService;

  ConvitesStatus _status = ConvitesStatus.carregando;
  List<Convite> _convites = const [];
  ApiException? _erro;
  int? _respondendo;

  ConvitesStatus get status => _status;
  List<Convite> get convites => List.unmodifiable(_convites);
  ApiException? get erro => _erro;
  bool get vazio => _convites.isEmpty;

  bool estaRespondendo(int conviteId) => _respondendo == conviteId;

  /// Falha silenciosa de propósito: convite é um extra da tela de grupos, e
  /// quem não tem rede não pode ficar com a lista de grupos bloqueada por isso.
  Future<void> carregar() async {
    _status = ConvitesStatus.carregando;
    _erro = null;
    notifyListeners();

    try {
      _convites = await _conviteService.lerConvites();
      _status = ConvitesStatus.pronto;
    } on ApiException catch (e) {
      _guardar(e);
    } on Exception catch (e) {
      _guardar(ApiException.inesperada(e));
    }
    notifyListeners();
  }

  /// Pull-to-refresh da tela de convites: a falha sobe.
  Future<void> atualizar() async {
    try {
      _convites = await _conviteService.lerConvites();
      _status = ConvitesStatus.pronto;
      _erro = null;
      notifyListeners();
    } on ApiException catch (e) {
      _guardar(e);
      rethrow;
    } on Exception catch (e) {
      _guardar(ApiException.inesperada(e));
      rethrow;
    }
  }

  Future<void> aceitar(Convite convite) => _responder(convite, () => _conviteService.aceitar(convite.id));

  Future<void> recusar(Convite convite) => _responder(convite, () => _conviteService.recusar(convite.id));

  Future<void> _responder(Convite convite, Future<void> Function() acao) async {
    _respondendo = convite.id;
    notifyListeners();

    try {
      await acao();
      _convites = [
        for (final atual in _convites)
          if (atual.id != convite.id) atual,
      ];
    } on ApiException {
      // Recusa do servidor costuma ser convite velho (já respondido, ou o grupo
      // sumiu): reler é o que tira o item morto da tela.
      await relerConvitesEmSilencio();
      rethrow;
    } finally {
      _respondendo = null;
      notifyListeners();
    }
  }

  /// Relê sem passar por "carregando": usado ao voltar para o app, quando o
  /// push pode não ter chegado. Falha mantém a lista que já estava.
  Future<void> relerConvitesEmSilencio() async {
    try {
      _convites = await _conviteService.lerConvites();
      _status = ConvitesStatus.pronto;
      _erro = null;
      notifyListeners();
    } on Exception catch (e) {
      debugPrint("Convites não puderam ser relidos: $e");
    }
  }

  void _guardar(ApiException erro) {
    _erro = erro;
    _status = ConvitesStatus.erro;
  }
}
