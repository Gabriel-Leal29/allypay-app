import "package:firebase_core/firebase_core.dart";
import "package:firebase_messaging/firebase_messaging.dart";
import "package:flutter/foundation.dart";
import "package:flutter/material.dart";
import "package:intl/date_symbol_data_local.dart";
import "package:intl/intl.dart";

import "package:allypay_app/app/app.dart";
import "package:allypay_app/core/push/mensageria_firebase.dart";
import "package:allypay_app/core/push/mensageria_push.dart";
import "package:allypay_app/firebase_options.dart";

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Formatação pt-BR (R$ 1.234,56, dd/MM) disponível em todo o app.
  Intl.defaultLocale = "pt_BR";
  await initializeDateFormatting("pt_BR");

  runApp(AllyPayApp(mensageria: await _iniciarPush()));
}

/// Push é aviso, não requisito: sem Firebase o app sobe normalmente
Future<MensageriaPush?> _iniciarPush() async {
  // Só o Android está configurado; o iOS depende da chave APNs.
  if (defaultTargetPlatform != TargetPlatform.android) {
    return null;
  }

  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    return MensageriaFirebase(FirebaseMessaging.instance);
  } on Exception catch (e) {
    // Ex.: aparelho sem Google Play Services.
    debugPrint("Firebase não subiu, push desligado: $e");
    return null;
  }
}
