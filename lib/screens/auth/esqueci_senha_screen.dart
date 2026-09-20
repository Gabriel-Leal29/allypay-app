import "package:flutter/material.dart";
import "package:go_router/go_router.dart";
import "package:provider/provider.dart";

import "package:allypay_app/app/router.dart";
import "package:allypay_app/core/network/api_exception.dart";
import "package:allypay_app/providers/auth_provider.dart";
import "package:allypay_app/widgets/error_message.dart";
import "package:allypay_app/widgets/forms/app_text_field.dart";

class EsqueciSenhaScreen extends StatefulWidget {
  const EsqueciSenhaScreen({super.key, this.emailInicial});

  final String? emailInicial;

  @override
  State<EsqueciSenhaScreen> createState() => _EsqueciSenhaScreenState();
}

class _EsqueciSenhaScreenState extends State<EsqueciSenhaScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController = TextEditingController(text: widget.emailInicial);

  bool _enviando = false;
  String? _erro;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    FocusScope.of(context).unfocus();

    setState(() {
      _enviando = true;
      _erro = null;
    });

    final email = _emailController.text.trim();
    final router = GoRouter.of(context);

    try {
      await context.read<AuthProvider>().solicitarCodigoDeRecuperacao(email);
      if (!mounted) {
        return;
      }
      router.pushNamed(AppRoutes.redefinirSenha, extra: email);
    } on ApiException catch (e) {
      if (!mounted) {
        return;
      }
      // Falha de conexão não é culpa do que o usuário digitou.
      if (e.falhaDeRede) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      } else {
        setState(() => _erro = e.message);
      }
    } on Exception catch (e) {
      debugPrint("Erro inesperado ao solicitar o código: $e");
      if (!mounted) {
        return;
      }
      setState(() => _erro = ApiException.mensagemPadrao(TipoFalha.desconhecido));
    } finally {
      if (mounted) {
        setState(() => _enviando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text("Esqueci minha senha")),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      "Informe o e-mail da sua conta e enviaremos um código de 6 dígitos para você criar uma senha nova.",
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      textAlign: TextAlign.justify,
                    ),
                    const SizedBox(height: 24),

                    AppTextField.email(
                      controller: _emailController,
                      enabled: !_enviando,
                      autofocus: widget.emailInicial?.isEmpty ?? true,
                      aoEnviar: _enviar,
                    ),

                    if (_erro != null) ...[const SizedBox(height: 8), ErrorMessage(_erro!)],

                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _enviando ? null : _enviar,
                      child: _enviando
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text("Enviar código"),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _enviando ? null : () => context.pop(),
                      child: const Text("Voltar para o login"),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
