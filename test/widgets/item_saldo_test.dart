import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";

import "package:allypay_app/app/theme/app_theme.dart";
import "package:allypay_app/model/auth/usuario_resumo.dart";
import "package:allypay_app/model/grupo/resumo_grupo.dart";
import "package:allypay_app/widgets/resumo/item_saldo.dart";

const _bruna = UsuarioResumo(id: 8, nome: "Bruna");

/// A Bruna deve: saldo negativo.
const _devendo = ParticipanteResumo(usuario: _bruna, pagou: 0, saldo: -17);

Widget _tela({VoidCallback? aoLembrar, bool jaLembrouHoje = false, bool enviando = false}) {
  return MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(
      body: ItemSaldo(
        participante: _devendo,
        ehVoce: false,
        aoLembrar: aoLembrar,
        jaLembrouHoje: jaLembrouHoje,
        enviandoLembrete: enviando,
      ),
    ),
  );
}

void main() {
  testWidgets("sem quem lembrar, o card não mostra sininho", (tester) async {
    await tester.pumpWidget(_tela());

    expect(find.byIcon(Icons.notifications_active_outlined), findsNothing);
    expect(find.byIcon(Icons.notifications_off_outlined), findsNothing);
  });

  testWidgets("o sininho chama de volta quem desenhou o card", (tester) async {
    var lembrou = 0;
    await tester.pumpWidget(_tela(aoLembrar: () => lembrou++));

    await tester.tap(find.byIcon(Icons.notifications_active_outlined));

    expect(lembrou, 1);
  });

  testWidgets("depois de lembrar hoje, o sino fica apagado e ainda responde", (tester) async {
    var toques = 0;
    await tester.pumpWidget(_tela(aoLembrar: () => toques++, jaLembrouHoje: true));

    expect(find.byIcon(Icons.notifications_active_outlined), findsNothing);
    await tester.tap(find.byIcon(Icons.notifications_off_outlined));

    // Continua clicável de propósito: é assim que a tela explica o porquê em
    // vez de deixar um botão morto.
    expect(toques, 1);
  });

  testWidgets("enquanto envia, o sino vira progresso", (tester) async {
    await tester.pumpWidget(_tela(aoLembrar: () {}, enviando: true));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byIcon(Icons.notifications_active_outlined), findsNothing);
  });
}
