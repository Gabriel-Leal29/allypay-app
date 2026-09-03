import 'package:flutter/material.dart';

import 'package:allypay_app/core/utils/validators.dart';
import 'package:flutter/services.dart';

class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.rotulo,
    this.controller,
    this.icone,
    this.dica,
    this.ajuda,
    this.sufixo,
    this.validator,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.sentences,
    this.autocorrect = true,
    this.obscureText = false,
    this.focusNode,
    this.proximoFoco,
    this.aoEnviar,
    this.enabled = true,
    this.maxLength,
    this.autovalidateMode = AutovalidateMode.onUnfocus,
    this.autofocus = false,
    this.textInputFormatter,
  });

  const AppTextField.email({
    super.key,
    this.controller,
    this.rotulo = 'E-mail',
    this.dica,
    this.ajuda,
    this.validator = Validators.email,
    this.focusNode,
    this.proximoFoco,
    this.textInputFormatter,
    this.aoEnviar,
    this.enabled = true,
    this.autovalidateMode = AutovalidateMode.onUnfocus,
    this.autofocus = false,
  }) : icone = Icons.mail_outline,
       sufixo = null,
       keyboardType = TextInputType.emailAddress,
       textCapitalization = TextCapitalization.none,
       autocorrect = false,
       obscureText = false,
       maxLength = null;

  AppTextField.dinheiro({
    super.key,
    this.controller,
    this.rotulo = 'Valor',
    this.ajuda,
    this.focusNode,
    this.proximoFoco,
    this.aoEnviar,
    this.enabled = true,
    this.autovalidateMode = AutovalidateMode.onUnfocus,
    this.autofocus = false,
  }) : icone = Icons.attach_money,
       dica = '0,00',
       sufixo = null,
       validator = Validators.valorMonetario,
       keyboardType = const TextInputType.numberWithOptions(decimal: true),
       textCapitalization = TextCapitalization.none,
       autocorrect = false,
       obscureText = false,
       maxLength = null,
       textInputFormatter = <TextInputFormatter>[
         FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
       ];

  final String rotulo;

  final IconData? icone;

  final String? dica;

  /// Texto fixo abaixo do campo, para a regra ser conhecida antes do erro.
  final String? ajuda;

  final Widget? sufixo;

  final FocusNode? proximoFoco;

  final VoidCallback? aoEnviar;

  final TextEditingController? controller;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final bool autocorrect;
  final bool obscureText;
  final FocusNode? focusNode;
  final bool enabled;
  final int? maxLength;
  final AutovalidateMode autovalidateMode;

  /// Abre o teclado já no campo — para formulário em bottom-sheet.
  final bool autofocus;

  final List<TextInputFormatter>? textInputFormatter;

  bool get _ultimoDoFormulario => proximoFoco == null;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      enabled: enabled,
      validator: validator,
      inputFormatters: textInputFormatter,
      autovalidateMode: autovalidateMode,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      autocorrect: autocorrect,
      obscureText: obscureText,
      maxLength: maxLength,
      textInputAction: _ultimoDoFormulario
          ? TextInputAction.done
          : TextInputAction.next,
      onFieldSubmitted: (_) {
        if (_ultimoDoFormulario) {
          aoEnviar?.call();
        } else {
          proximoFoco!.requestFocus();
        }
      },
      decoration: InputDecoration(
        labelText: rotulo,
        hintText: dica,
        helperText: ajuda,
        prefixIcon: icone == null ? null : Icon(icone),
        suffixIcon: sufixo,
      ),
    );
  }
}
