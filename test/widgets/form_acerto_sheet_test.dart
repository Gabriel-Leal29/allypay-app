import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";

import "package:allypay_app/app/theme/app_theme.dart";
import "package:allypay_app/model/auth/usuario_resumo.dart";
import "package:allypay_app/widgets/pagamento/form_acerto_sheet.dart";

const _candidatos = [
  UsuarioResumo(id: 8, nome: "Bruna"),
  UsuarioResumo(id: 9, nome: "Maria Fernanda de Souza Albuquerque Rodrigues"),
];

void main() {
  testWidgets("o menu de quem recebeu cabe no campo, num celular", (tester) async {
    // Tela de celular: é onde o menu estourava a largura do sheet.
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: FormAcertoSheet(candidatos: _candidatos, aoConfirmar: (_) async {}),
        ),
      ),
    );

    final campo = tester.getRect(find.byType(DropdownButtonFormField<UsuarioResumo>));

    await tester.tap(find.byType(DropdownButtonFormField<UsuarioResumo>));
    await tester.pumpAndSettle();

    // A única lista rolável aberta por cima do formulário é o menu.
    final menu = tester.getRect(find.byType(Scrollable).last);

    expect(menu.left, greaterThanOrEqualTo(campo.left));
    expect(menu.right, lessThanOrEqualTo(campo.right));
    // Nome comprido não estoura a linha: o teste quebraria com o overflow.
    expect(tester.takeException(), isNull);
  });
}
