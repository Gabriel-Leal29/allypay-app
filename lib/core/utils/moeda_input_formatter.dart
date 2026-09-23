import "package:flutter/services.dart";

import "package:allypay_app/core/utils/formatters.dart";

class MoedaInputFormatter extends TextInputFormatter {
  const MoedaInputFormatter();

  static const _maximoDeDigitos = 11;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue antigo, TextEditingValue novo) {
    final digitos = novo.text.replaceAll(RegExp(r"\D"), "");

    if (digitos.isEmpty) {
      return TextEditingValue.empty;
    }
    if (digitos.length > _maximoDeDigitos) {
      return antigo;
    }

    final texto = Formatters.valorParaEdicao(int.parse(digitos) / 100);

    return TextEditingValue(
      text: texto,
      selection: TextSelection.collapsed(offset: texto.length),
    );
  }
}
