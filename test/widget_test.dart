// Smoke test mínimo para o esqueleto do app.
// Os testes de verdade ficam para a etapa final do TCC.

import 'package:allypay_app/app/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

void main() {
  setUpAll(() async {
    Intl.defaultLocale = 'pt_BR';
    await initializeDateFormatting('pt_BR');
  });

  testWidgets('app abre no Dashboard com as três abas', (tester) async {
    await tester.pumpWidget(const AllyPayApp());
    await tester.pumpAndSettle();

    expect(find.text('Início'), findsWidgets);
    expect(find.text('Grupos'), findsOneWidget);
    expect(find.text('Perfil'), findsOneWidget);
  });
}
