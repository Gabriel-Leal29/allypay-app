import "package:flutter_test/flutter_test.dart";

import "package:allypay_app/core/config/api_config.dart";

void main() {
  test("sem --dart-define, a base URL é a de produção", () {
    // O build que esquecer a flag tem que sair apontando para produção: no
    // release o Android nem deixa falar `http://`.
    expect(ApiConfig.baseUrl, startsWith("https://"));
  });
}
