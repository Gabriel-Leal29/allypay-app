import 'package:allypay_app/model/notificacao/mensagem_push.dart';

/// O que o app usa do FCM. Fica atrás desta interface para o service não
/// conhecer o SDK, como acontece com Dio e drift.
abstract interface class MensageriaPush {
  Future<void> pedirPermissao();

  Future<String?> obterToken();

  /// Invalida o token no próprio FCM, sem precisar da API.
  Future<void> invalidarToken();

  Stream<String> get tokenRenovado;

  Stream<MensagemPush> get mensagensComAppAberto;

  Stream<MensagemPush> get toquesComAppEmSegundoPlano;

  /// A notificação tocada que abriu o app fechado, se houver.
  Future<MensagemPush?> obterMensagemQueAbriuOApp();
}

/// Push desligado: usado no teste e quando o Firebase não sobe.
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
