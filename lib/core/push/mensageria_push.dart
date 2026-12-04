import "package:allypay_app/model/notificacao/mensagem_push.dart";

abstract interface class MensageriaPush {
  Future<void> pedirPermissao();

  Future<String?> obterToken();

  Future<void> invalidarToken();

  Stream<String> get tokenRenovado;

  Stream<MensagemPush> get mensagensComAppAberto;

  Stream<MensagemPush> get toquesComAppEmSegundoPlano;

  Future<MensagemPush?> obterMensagemQueAbriuOApp();
}

class MensageriaDesligada implements MensageriaPush {
  const MensageriaDesligada();

  @override
  Future<void> pedirPermissao() async {}

  @override
  Future<String?> obterToken() async => null;

  @override
  Future<void> invalidarToken() async {}

  @override
  Stream<String> get tokenRenovado => const Stream.empty();

  @override
  Stream<MensagemPush> get mensagensComAppAberto => const Stream.empty();

  @override
  Stream<MensagemPush> get toquesComAppEmSegundoPlano => const Stream.empty();

  @override
  Future<MensagemPush?> obterMensagemQueAbriuOApp() async => null;
}
