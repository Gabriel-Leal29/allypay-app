import "package:flutter/material.dart";

import "package:allypay_app/core/network/api_exception.dart";
import "package:allypay_app/core/utils/validators.dart";
import "package:allypay_app/widgets/error_message.dart";
import "package:allypay_app/widgets/forms/app_password_field.dart";

class ExcluirContaSheet extends StatefulWidget {
  const ExcluirContaSheet({super.key, required this.aoConfirmar});

  final Future<void> Function(String senha) aoConfirmar;

  /// Devolve `true` quando a API aceitou a exclusão.
  static Future<bool?> mostrar(BuildContext context, {required Future<void> Function(String senha) aoConfirmar}) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: ExcluirContaSheet(aoConfirmar: aoConfirmar),
      ),
    );
  }

  @override
  State<ExcluirContaSheet> createState() => _ExcluirContaSheetState();
}

class _ExcluirContaSheetState extends State<ExcluirContaSheet> {
  final _formKey = GlobalKey<FormState>();
  final _senhaController = TextEditingController();

  bool _excluindo = false;
  String? _erro;

  @override
  void dispose() {
    _senhaController.dispose();
    super.dispose();
  }

  Future<void> _confirmar() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _excluindo = true;
      _erro = null;
    });

    try {
      await widget.aoConfirmar(_senhaController.text);
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      // "Senha incorreta." chega como 400 e fica inline: o usuário continua
      // logado e pode tentar de novo.
      if (!mounted) {
        return;
      }
      setState(() {
        _erro = e.message;
        _excluindo = false;
      });
    } on Exception catch (e) {
      debugPrint("Erro inesperado ao excluir a conta: $e");
      if (!mounted) {
        return;
      }
      setState(() {
        _erro = ApiException.mensagemPadrao(TipoFalha.desconhecido);
        _excluindo = false;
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
              Text("Confirme sua senha", style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(
                "Depois disso a conta é excluída e não há como voltar atrás.",
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                textAlign: TextAlign.justify,
              ),
              const SizedBox(height: 16),
              AppPasswordField(
                rotulo: "Senha atual",
                controller: _senhaController,
                validator: Validators.senhaAtual,
                aoEnviar: _confirmar,
                enabled: !_excluindo,
              ),
              if (_erro != null) ...[const SizedBox(height: 12), ErrorMessage(_erro!)],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _excluindo ? null : _confirmar,
                style: FilledButton.styleFrom(
                  backgroundColor: theme.colorScheme.error,
                  foregroundColor: theme.colorScheme.onError,
                ),
                child: _excluindo
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text("Excluir minha conta"),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _excluindo ? null : () => Navigator.of(context).pop(false),
                child: const Text("Cancelar"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
