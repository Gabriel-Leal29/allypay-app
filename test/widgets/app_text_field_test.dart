import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";

import "package:allypay_app/widgets/forms/app_text_field.dart";

void main() {
  testWidgets("o campo de dinheiro formata o que o usuário digita", (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: AppTextField.dinheiro(controller: controller)),
      ),
    );

    await tester.enterText(find.byType(TextField), "1550");

    // A tela lê o controller na hora de enviar: é ele que precisa sair mascarado.
    expect(controller.text, "15,50");
  });
}
