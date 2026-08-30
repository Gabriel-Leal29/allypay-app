import 'package:flutter/material.dart';

import 'package:allypay_app/core/network/api_exception.dart';
import 'package:allypay_app/core/utils/validators.dart';
import 'package:allypay_app/widgets/error_message.dart';
import 'package:allypay_app/widgets/forms/app_password_field.dart';

class FormSenhaSheet extends StatefulWidget {
  const FormSenhaSheet({super.key, required this.aoConfirmar});

  final Future<void> Function(String senhaAtual, String senhaNova) aoConfirmar;

  /// Devolve `true` quando a API aceitou a troca.
  static Future<bool?> mostrar(
    BuildContext context, {
    required Future<void> Function(String senhaAtual, String senhaNova)
    aoConfirmar,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: FormSenhaSheet(aoConfirmar: aoConfirmar),
      ),
    );
  }

  @override
  State<FormSenhaSheet> createState() => _FormSenhaSheetState();
}

class _FormSenhaSheetState extends State<FormSenhaSheet> {
  final _formKey = GlobalKey<FormState>();
  final _atualController = TextEditingController();
  final _novaController = TextEditingController();
  final _confirmacaoController = TextEditingController();
  final _focoNova = FocusNode();
  final _focoConfirmacao = FocusNode();

  bool _salvando = false;
  String? _erro;

  @override
  void dispose() {
    _atualController.dispose();
    _novaController.dispose();
    _confirmacaoController.dispose();
    _focoNova.dispose();
    _focoConfirmacao.dispose();
    super.dispose();
  }

  String? _validarNova(String? valor) {
    final erro = Validators.senhaNova(valor);
    if (erro != null) return erro;
    // Trocar pela mesma senha derrubaria todas as sessões à toa.
    if (valor == _atualController.text) {
      return 'A nova senha deve ser diferente da atual.';
    }
    return null;
  }

  String? _validarConfirmacao(String? valor) {
    if (valor == null || valor.isEmpty) return 'Repita a nova senha.';
    if (valor != _novaController.text) return 'As senhas não conferem.';
    return null;
  }

  Future<void> _confirmar() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _salvando = true;
      _erro = null;
    });

    try {
      await widget.aoConfirmar(_atualController.text, _novaController.text);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      // "Senha atual incorreta." chega aqui como 400 e fica inline no formulário.
      if (!mounted) return;
      setState(() {
        _erro = e.message;
        _salvando = false;
      });
    } on Exception catch (e) {
      debugPrint('Erro inesperado ao alterar a senha: $e');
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
              Text('Alterar senha', style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(
                'Ao trocar a senha, você sairá deste e dos outros aparelhos.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              AppPasswordField(
                rotulo: 'Senha atual',
                controller: _atualController,
                validator: Validators.senhaAtual,
                proximoFoco: _focoNova,
                enabled: !_salvando,
              ),
              const SizedBox(height: 12),
              // Não usa o preset `.nova`: ele fixa o validator e perderíamos a
              // checagem de "diferente da atual".
              AppPasswordField(
                rotulo: 'Nova senha',
                ajuda: 'Mínimo de 6 caracteres.',
                controller: _novaController,
                validator: _validarNova,
                focusNode: _focoNova,
                proximoFoco: _focoConfirmacao,
                enabled: !_salvando,
              ),
              const SizedBox(height: 12),
              AppPasswordField(
                rotulo: 'Repita a nova senha',
                controller: _confirmacaoController,
                validator: _validarConfirmacao,
                focusNode: _focoConfirmacao,
                aoEnviar: _confirmar,
                enabled: !_salvando,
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
                    : const Text('Alterar senha'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
