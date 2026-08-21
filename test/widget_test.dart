// Smoke test mínimo: o app sobe inteiro, monta o grafo de dependências e
// decide para onde ir. Os testes de tela ficam para a etapa final do TCC.

import 'package:allypay_app/app/app.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

/// Sem plataforma, não há keychain: o canal responde vazio e o app conclui que
/// não existe sessão salva.
void _secureStorageVazio() {
  TestDefaultBinaryMessengerBinding
      .instance
      .defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
        (chamada) async => chamada.method == 'readAll' ? <String, String>{} : null,
      );
}

void main() {
  setUpAll(() async {
    Intl.defaultLocale = 'pt_BR';
    await initializeDateFormatting('pt_BR');
  });

  testWidgets('sem sessão salva, o app abre no login', (tester) async {
    _secureStorageVazio();

    await tester.pumpWidget(const AllyPayApp());
    await tester.pumpAndSettle();

    expect(find.text('Entrar'), findsOneWidget);
    expect(find.text('Criar conta'), findsOneWidget);
  });
}
