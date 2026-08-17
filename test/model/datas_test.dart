import 'package:flutter_test/flutter_test.dart';

import 'package:allypay_app/core/utils/datas.dart';

void main() {
  test('hoje não vai no corpo: quem carimba é o servidor', () {
    expect(Datas.paraEnvio(DateTime.now()), isNull);
  });

  test('data escolhida pelo usuário vai como está', () {
    final ontem = DateTime.now().subtract(const Duration(days: 1));
    expect(Datas.paraEnvio(ontem), ontem);
  });

  test('a hora do dia não muda a decisão', () {
    final agora = DateTime.now();
    final hojeCedo = DateTime(agora.year, agora.month, agora.day, 0, 1);
    final hojeTarde = DateTime(agora.year, agora.month, agora.day, 23, 59);

    expect(Datas.paraEnvio(hojeCedo), isNull);
    expect(Datas.paraEnvio(hojeTarde), isNull);
  });
}
