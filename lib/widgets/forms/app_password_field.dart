import 'package:flutter/material.dart';

import 'package:allypay_app/core/utils/validators.dart';
import 'package:allypay_app/widgets/forms/app_text_field.dart';

class AppPasswordField extends StatefulWidget {
  const AppPasswordField({
    super.key,
    this.controller,
    this.rotulo = 'Senha',
    this.ajuda,
    this.validator = Validators.senha,
    this.focusNode,
    this.proximoFoco,
    this.aoEnviar,
    this.enabled = true,
  });

  /// Preset de senha nova (cadastro): já cobra o mínimo de 6 caracteres que a
  /// API exige.
  const AppPasswordField.nova({
    super.key,
    this.controller,
    this.rotulo = 'Senha',
    this.ajuda = 'Mínimo de 6 caracteres.',
    this.focusNode,
    this.proximoFoco,
    this.aoEnviar,
    this.enabled = true,
  }) : validator = Validators.senhaNova;

  final String rotulo;
  final String? ajuda;
  final TextEditingController? controller;
  final FormFieldValidator<String>? validator;
  final FocusNode? focusNode;
  final FocusNode? proximoFoco;
  final VoidCallback? aoEnviar;
  final bool enabled;

  @override
  State<AppPasswordField> createState() => _AppPasswordFieldState();
}

class _AppPasswordFieldState extends State<AppPasswordField> {
  bool _visivel = false;

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      rotulo: widget.rotulo,
      controller: widget.controller,
      ajuda: widget.ajuda,
      icone: Icons.lock_outline,
      obscureText: !_visivel,
      autocorrect: false,
      textCapitalization: TextCapitalization.none,
      validator: widget.validator,
      focusNode: widget.focusNode,
      proximoFoco: widget.proximoFoco,
      aoEnviar: widget.aoEnviar,
      enabled: widget.enabled,
      sufixo: IconButton(
        onPressed: () => setState(() => _visivel = !_visivel),
        icon: Icon(
          _visivel ? Icons.visibility_off_outlined : Icons.visibility_outlined,
        ),
        tooltip: _visivel ? 'Ocultar senha' : 'Mostrar senha',
      ),
    );
  }
}
