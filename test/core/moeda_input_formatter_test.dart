import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";

import "package:allypay_app/core/utils/formatters.dart";
import "package:allypay_app/core/utils/moeda_input_formatter.dart";

const _mascara = MoedaInputFormatter();

/// O que aparece no campo depois de digitar [teclas] em um campo vazio, tecla
/// por tecla, como o Android faz.
String _digitando(String teclas) {
  var valor = TextEditingValue.empty;
  for (final tecla in teclas.split("")) {
    valor = _mascara.formatEditUpdate(valor, TextEditingValue(text: "${valor.text}$tecla"));
  }
  return valor.text;
}

void main() {
  test("os dígitos entram como centavos, da direita para a esquerda", () {
    expect(_digitando("1"), "0,01");
    expect(_digitando("15"), "0,15");
    expect(_digitando("1550"), "15,50");
    expect(_digitando("33300"), "333,00");
  });

  test("o milhar ganha ponto sozinho", () {
    expect(_digitando("150000"), "1.500,00");
  });

  test("separador digitado à mão não entra", () {
    // O bug que começou isto: "15,,,,,,4" no campo.
    expect(_digitando("15,,,,,,4"), "1,54");
    expect(_digitando("15.....3"), "1,53");
  });

  test("apagar devolve o dígito, também da direita para a esquerda", () {
    const antes = TextEditingValue(text: "15,50");

    final depois = _mascara.formatEditUpdate(antes, const TextEditingValue(text: "15,5"));

    expect(depois.text, "1,55");
  });

  test("campo sem dígito nenhum fica vazio", () {
    const antes = TextEditingValue(text: "0,05");

    expect(_mascara.formatEditUpdate(antes, const TextEditingValue(text: "")).text, "");
    // Colar letras não deixa lixo para trás.
    expect(_mascara.formatEditUpdate(antes, const TextEditingValue(text: "abc")).text, "");
  });

  test("passou do teto, a tecla é ignorada", () {
    const noTeto = TextEditingValue(text: "999.999.999,99");

    final depois = _mascara.formatEditUpdate(noTeto, const TextEditingValue(text: "999.999.999,999"));

    expect(depois.text, noTeto.text);
  });

  test("o cursor fica no fim do texto", () {
    final valor = _mascara.formatEditUpdate(TextEditingValue.empty, const TextEditingValue(text: "1550"));

    expect(valor.selection, TextSelection.collapsed(offset: valor.text.length));
  });

  test("o que a máscara escreve, o app consegue ler de volta", () {
    expect(Formatters.valorDeTexto(_digitando("150000")), 1500.00);
    expect(Formatters.valorDeTexto(_digitando("1550")), 15.50);
  });

  test("o valor que abre o formulário de edição já está no formato da máscara", () {
    // A tela preenche o campo com isto ao editar uma despesa.
    expect(Formatters.valorParaEdicao(1500), _digitando("150000"));
    expect(Formatters.valorParaEdicao(15.5), _digitando("1550"));
  });
}
