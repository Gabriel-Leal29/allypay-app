import 'package:flutter/material.dart';

import 'package:allypay_app/core/network/api_exception.dart';
import 'package:allypay_app/widgets/error_message.dart';
import 'package:allypay_app/widgets/forms/app_text_field.dart';

/// Bottom-sheet de **um campo de texto** — nome do grupo, e-mail de
/// participante, e o que mais vier com essa cara.
///
/// O sheet é dono do próprio progresso e do próprio erro: ele só fecha quando a
/// ação dá certo. Se fechasse antes, o erro apareceria numa tela onde o usuário
/// já não tem o campo para corrigir.
class FormTextoSheet extends StatefulWidget {
  const FormTextoSheet({
    super.key,
    required this.titulo,
    required this.rotulo,
    required this.textoBotao,
    required this.aoConfirmar,
    this.icone,
    this.validator,
    this.valorInicial,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.sentences,
  });

  final String titulo;
  final String rotulo;
  final String textoBotao;
  final IconData? icone;
  final FormFieldValidator<String>? validator;
  final String? valorInicial;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;

  /// Ação que pode falhar — deve lançar [ApiException] como o resto do app.
  final Future<void> Function(String valor) aoConfirmar;

  /// Abre o sheet. Devolve `true` quando a ação foi concluída.
  static Future<bool?> mostrar(
    BuildContext context, {
    required String titulo,
    required String rotulo,
    required String textoBotao,
    required Future<void> Function(String valor) aoConfirmar,
    IconData? icone,
    FormFieldValidator<String>? validator,
    String? valorInicial,
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.sentences,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      // O teclado precisa empurrar o sheet, não cobrir o campo.
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: FormTextoSheet(
          titulo: titulo,
          rotulo: rotulo,
          textoBotao: textoBotao,
          aoConfirmar: aoConfirmar,
          icone: icone,
          validator: validator,
          valorInicial: valorInicial,
          keyboardType: keyboardType,
          textCapitalization: textCapitalization,
        ),
      ),
    );
  }

  @override
  State<FormTextoSheet> createState() => _FormTextoSheetState();
}

class _FormTextoSheetState extends State<FormTextoSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _ctrl = TextEditingController(
    text: widget.valorInicial,
  );

  bool _salvando = false;
  String? _erro;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _confirmar() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _salvando = true;
      _erro = null;
    });

    try {
      await widget.aoConfirmar(_ctrl.text.trim());
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = e.message;
        _salvando = false;
      });
    } on Exception catch (e) {
      debugPrint('Erro inesperado no formulário "${widget.titulo}": $e');
      if (!mounted) return;
      setState(() {
        _erro = ApiException.mensagemPadrao(TipoFalha.desconhecido);
        _salvando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(widget.titulo, style: theme.textTheme.titleLarge),
              const SizedBox(height: 16),
              AppTextField(
                rotulo: widget.rotulo,
                controller: _ctrl,
                icone: widget.icone,
                validator: widget.validator,
                keyboardType: widget.keyboardType,
                textCapitalization: widget.textCapitalization,
                aoEnviar: _confirmar,
                autofocus: true,
              ),
              if (_erro != null) ...[
                const SizedBox(height: 12),
                ErrorMessage(_erro!),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _salvando ? null : _confirmar,
                child: _salvando
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(widget.textoBotao),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
