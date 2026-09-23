import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";

import "package:allypay_app/app/theme/app_theme.dart";

const _nomes = ["Gabriel", "Bruna Marquezine de Oliveira"];

/// Um campo igual ao de "Quem recebeu" do acerto, com a mesma margem lateral do
/// bottom-sheet.
Widget _tela(ThemeData tema) {
  return MaterialApp(
    theme: tema,
    home: Scaffold(
      body: Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: DropdownButtonFormField<String>(
          initialValue: _nomes.first,
          decoration: const InputDecoration(labelText: "Quem recebeu", prefixIcon: Icon(Icons.person_outline)),
          items: [for (final nome in _nomes) DropdownMenuItem(value: nome, child: Text(nome))],
          onChanged: (_) {},
        ),
      ),
    ),
  );
}

void main() {
  for (final (nome, tema) in [("claro", AppTheme.light), ("escuro", AppTheme.dark)]) {
    testWidgets("no tema $nome, o menu do dropdown não passa da largura do campo", (tester) async {
      await tester.pumpWidget(_tela(tema));
      final campo = tester.getRect(find.byType(DropdownButtonFormField<String>));

      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();

      // A única lista rolável da tela é o próprio menu aberto.
      final menu = tester.getRect(find.byType(Scrollable).first);

      expect(menu.left, greaterThanOrEqualTo(campo.left));
      expect(menu.right, lessThanOrEqualTo(campo.right));
    });
  }
}
