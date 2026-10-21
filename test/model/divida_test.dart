import "package:flutter_test/flutter_test.dart";

import "package:allypay_app/model/auth/usuario_resumo.dart";
import "package:allypay_app/model/grupo/divida.dart";

const _gabriel = UsuarioResumo(id: 7, nome: "Gabriel");
const _bruna = UsuarioResumo(id: 8, nome: "Bruna");
const _andre = UsuarioResumo(id: 9, nome: "André");

Divida _divida(UsuarioResumo devedor, UsuarioResumo credor) => Divida(devedor: devedor, credor: credor, valor: 20);

void main() {
  test("sem dívida nenhuma, ninguém paga você", () {
    expect(Divida.devedoresDe(const [], _gabriel.id), isEmpty);
  });

  test("quem paga você entra; quem paga outro, não", () {
    // O André está negativo no grupo, mas quem ele paga é a Bruna: lembrar ele
    // seria cobrar uma dívida que não é sua.
    final dividas = [_divida(_bruna, _gabriel), _divida(_andre, _bruna)];

    expect(Divida.devedoresDe(dividas, _gabriel.id), {_bruna.id});
  });

  test("quem você paga não entra", () {
    expect(Divida.devedoresDe([_divida(_gabriel, _bruna)], _gabriel.id), isEmpty);
  });

  test("dois devedores seus entram os dois", () {
    final dividas = [_divida(_bruna, _gabriel), _divida(_andre, _gabriel)];

    expect(Divida.devedoresDe(dividas, _gabriel.id), {_bruna.id, _andre.id});
  });

  test("sem usuário logado, ninguém paga ninguém", () {
    expect(Divida.devedoresDe([_divida(_bruna, _gabriel)], null), isEmpty);
  });
}
