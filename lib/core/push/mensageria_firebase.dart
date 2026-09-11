import 'package:firebase_messaging/firebase_messaging.dart';

import 'package:allypay_app/core/push/mensageria_push.dart';
import 'package:allypay_app/model/notificacao/mensagem_push.dart';

class MensageriaFirebase implements MensageriaPush {
  const MensageriaFirebase(this._fcm);

  final FirebaseMessaging _fcm;

  @override
  Future<void> pedirPermissao() async {
    await _fcm.requestPermission();
  }

  @override
  Future<String?> obterToken() => _fcm.getToken();

  @override
  Future<void> invalidarToken() => _fcm.deleteToken();

  @override
  Stream<String> get tokenRenovado => _fcm.onTokenRefresh;

  @override
  Stream<MensagemPush> get mensagensComAppAberto => FirebaseMessaging.onMessage.map(_paraMensagem);

  @override
  Stream<MensagemPush> get toquesComAppEmSegundoPlano => FirebaseMessaging.onMessageOpenedApp.map(_paraMensagem);

  @override
  Future<MensagemPush?> obterMensagemQueAbriuOApp() async {
    final mensagem = await _fcm.getInitialMessage();
    return mensagem == null ? null : _paraMensagem(mensagem);
  }

  MensagemPush _paraMensagem(RemoteMessage mensagem) {
    return MensagemPush.fromData(
      titulo: mensagem.notification?.title,
      corpo: mensagem.notification?.body,
      data: mensagem.data,
    );
  }
}
