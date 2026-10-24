import "dart:async";

import "package:flutter/material.dart";
import "package:go_router/go_router.dart";

import "package:allypay_app/app/router.dart";
import "package:allypay_app/core/push/mensageria_push.dart";
import "package:allypay_app/model/notificacao/mensagem_push.dart";
import "package:allypay_app/model/notificacao/tipo_mensagem_push.dart";
import "package:allypay_app/providers/auth_provider.dart";
import "package:allypay_app/service/notificacao_service.dart";

/// Liga os eventos do FCM à tela: aviso com o app aberto, navegação pelo toque
/// e reenvio do token renovado. Fica em `app/` porque precisa do router e do
/// messenger, que só existem na raiz.
class NotificacoesPush {
  NotificacoesPush({
    required MensageriaPush mensageria,
    required NotificacaoService notificacaoService,
    required AuthProvider auth,
    required GoRouter router,
    required GlobalKey<ScaffoldMessengerState> messenger,
  }) : _mensageria = mensageria,
       _notificacaoService = notificacaoService,
       _auth = auth,
       _router = router,
       _messenger = messenger;

  final MensageriaPush _mensageria;
  final NotificacaoService _notificacaoService;
  final AuthProvider _auth;
  final GoRouter _router;
  final GlobalKey<ScaffoldMessengerState> _messenger;

  final _gruposAtualizados = StreamController<int>.broadcast();
  final _convitesAtualizados = StreamController<void>.broadcast();
  final _inscricoes = <StreamSubscription<Object?>>[];

  /// O toque pode chegar com o app ainda no login: o grupo espera a entrada.
  MensagemPush? _toquePendente;

  /// `idLocal` do grupo cuja novidade já está no cache.
  Stream<int> get gruposAtualizados => _gruposAtualizados.stream;

  /// Chegou convite novo. Não tem id de grupo útil: convite não vive no cache,
  /// quem relê é o provider.
  Stream<void> get convitesAtualizados => _convitesAtualizados.stream;

  bool get _logado => _auth.status == AuthStatus.authenticated;

  Future<void> iniciar() async {
    _inscricoes
      ..add(_mensageria.tokenRenovado.listen(_aoRenovarToken))
      ..add(_mensageria.mensagensComAppAberto.listen(_aoReceberComAppAberto))
      ..add(_mensageria.toquesComAppEmSegundoPlano.listen(_aoTocar));
    _auth.addListener(_abrirToquePendente);

    final inicial = await _mensageria.obterMensagemQueAbriuOApp();
    if (inicial != null) {
      _aoTocar(inicial);
    }
  }

  void dispose() {
    _auth.removeListener(_abrirToquePendente);
    for (final inscricao in _inscricoes) {
      inscricao.cancel();
    }
    _gruposAtualizados.close();
    _convitesAtualizados.close();
  }

  Future<void> _aoRenovarToken(String token) async {
    // Deslogado não há Bearer; a próxima entrada registra o token novo.
    if (!_logado) {
      return;
    }
    try {
      await _notificacaoService.registrarTokenRenovado(token);
    } on Exception catch (e) {
      debugPrint("Push: não registrou o token renovado: $e");
    }
  }

  Future<void> _aoReceberComAppAberto(MensagemPush mensagem) async {
    if (!_logado) {
      return;
    }
    _mostrarAviso(mensagem);

    // Convite não tem grupo para sincronizar: quem foi convidado ainda não pode
    // ver esse grupo — o `GET /grupos/{id}` responderia 403.
    if (mensagem.tipo == TipoMensagemPush.convite) {
      _avisarConvites();
      return;
    }

    final idLocal = await _grupoDaMensagem(mensagem); // sync grupo
    if (idLocal != null) {
      await _sincronizarEAvisar(idLocal, mensagem.tipo);
    } // sync despesa/pagamento
  }

  Future<int?> _grupoDaMensagem(MensagemPush mensagem) async {
    // Sem usuário na sessão não há cache para procurar: o push só chega aqui
    // com alguém logado, mas o toque pode cair no meio de um logout.
    final usuarioId = _auth.usuario?.id;
    if (usuarioId == null) {
      return null;
    }

    try {
      return await _notificacaoService.sincronizarGrupoDaMensagem(mensagem, usuarioId);
    } on Exception catch (e) {
      debugPrint("Push: o grupo ${mensagem.grupoRemoto} não foi encontrado: $e");
      return null;
    }
  }

  /// Traz a novidade para o cache e avisa: quem mostra dados deste grupo só relê.
  Future<void> _sincronizarEAvisar(int idLocal, TipoMensagemPush tipo) async {
    try {
      await _notificacaoService.sincronizarNovidadeDoGrupo(idLocal, tipo);
      if (!_gruposAtualizados.isClosed) {
        _gruposAtualizados.add(idLocal);
      }
    } on Exception catch (e) {
      debugPrint("Push: não sincronizou o grupo da notificação: $e");
    }
  }

  void _mostrarAviso(MensagemPush mensagem) {
    final corpo = mensagem.corpo;

    _messenger.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          // Com ação, o padrão é ficar na tela até alguém tocar.
          persist: false,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(mensagem.titulo ?? "Novidade em um grupo", style: const TextStyle(fontWeight: FontWeight.w600)),
              if (corpo != null) Text(corpo),
            ],
          ),
          action: mensagem.grupoRemoto == null && mensagem.tipo != TipoMensagemPush.convite
              ? null
              : SnackBarAction(label: "Ver", onPressed: () => unawaited(_abrir(mensagem))),
        ),
      );
  }

  void _aoTocar(MensagemPush mensagem) {
    // Convite tem destino próprio, mesmo sem grupo no payload.
    if (mensagem.grupoRemoto == null && mensagem.tipo != TipoMensagemPush.convite) {
      return;
    }
    _toquePendente = mensagem;
    _abrirToquePendente();
  }

  /// Também ouve o [AuthProvider], para rodar de novo quando o usuário entra.
  void _abrirToquePendente() {
    final mensagem = _toquePendente;
    if (mensagem == null || !_logado) {
      return;
    }
    _toquePendente = null;
    unawaited(_abrir(mensagem));
  }

  Future<void> _abrir(MensagemPush mensagem) async {
    // O convite leva para a lista de convites, não para o grupo: entrar nele é
    // justamente o que ainda não aconteceu.
    if (mensagem.tipo == TipoMensagemPush.convite) {
      _avisarConvites();
      _router.goNamed(AppRoutes.convites);
      return;
    }

    final idLocal = await _grupoDaMensagem(mensagem);

    // Sem o grupo (sem rede, ou a pessoa saiu dele), a lista é o melhor destino.
    if (idLocal == null) {
      _router.goNamed(AppRoutes.grupos);
      return;
    }

    final aba = _abaDo(mensagem.tipo);
    _router.goNamed(
      AppRoutes.grupoDetalhe,
      pathParameters: {AppRoutes.grupoIdParam: "$idLocal"},
      queryParameters: {AppRoutes.abaParam: ?aba},
    );

    // Navega primeiro, sincroniza depois: a tela pode já estar aberta — o app
    // estava minimizado nela — e aí ela não nasce de novo nem busca sozinha.
    await _sincronizarEAvisar(idLocal, mensagem.tipo);
  }

  void _avisarConvites() {
    if (!_convitesAtualizados.isClosed) {
      _convitesAtualizados.add(null);
    }
  }

  /// Tipo que o app ainda não conhece abre o grupo na aba de sempre.
  String? _abaDo(TipoMensagemPush tipo) => switch (tipo) {
    TipoMensagemPush.despesa => AppRoutes.abaDespesas,
    TipoMensagemPush.pagamento => AppRoutes.abaAcertos,
    // Convite não chega aqui: ele nem abre grupo.
    TipoMensagemPush.convite || TipoMensagemPush.desconhecido => null,
  };
}
