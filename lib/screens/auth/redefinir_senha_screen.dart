import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:go_router/go_router.dart";
import "package:provider/provider.dart";

import "package:allypay_app/app/router.dart";
import "package:allypay_app/core/network/api_exception.dart";
import "package:allypay_app/core/utils/validators.dart";
import "package:allypay_app/providers/auth_provider.dart";
import "package:allypay_app/widgets/error_message.dart";
import "package:allypay_app/widgets/forms/app_password_field.dart";
import "package:allypay_app/widgets/forms/app_text_field.dart";

class RedefinirSenhaScreen extends StatefulWidget {
  const RedefinirSenhaScreen({super.key, required this.email});

  final String email;

  @override
  State<RedefinirSenhaScreen> createState() => _RedefinirSenhaScreenState();
}

class _RedefinirSenhaScreenState extends State<RedefinirSenhaScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codigoController = TextEditingController();
  final _senhaController = TextEditingController();
  final _senhaFocus = FocusNode();

  bool _redefinindo = false;
  bool _reenviando = false;
  String? _erro;

  bool get _ocupado => _redefinindo || _reenviando;

  @override
  void dispose() {
    _codigoController.dispose();
    _senhaController.dispose();
    _senhaFocus.dispose();
    super.dispose();
  }

  Future<void> _redefinir() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    FocusScope.of(context).unfocus();

    setState(() {
      _redefinindo = true;
      _erro = null;
    });

    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);

    try {
      await context.read<AuthProvider>().redefinirSenha(
        email: widget.email,
        codigo: _codigoController.text.trim(),
        senhaNova: _senhaController.text,
      );
      messenger.showSnackBar(const SnackBar(content: Text("Senha redefinida, entre novamente.")));

      router.goNamed(AppRoutes.login);
    } on ApiException catch (e) {
      if (!mounted) {
        return;
      }
      if (e.falhaDeRede) {
        messenger.showSnackBar(SnackBar(content: Text(e.message)));
      } else {
        setState(() => _erro = e.message);
      }
    } on Exception catch (e) {
      debugPrint("Erro inesperado ao redefinir a senha: $e");
      if (!mounted) {
        return;
      }
      setState(() => _erro = ApiException.mensagemPadrao(TipoFalha.desconhecido));
    } finally {
      if (mounted) {
        setState(() => _redefinindo = false);
      }
    }
  }

  Future<void> _reenviar() async {
    setState(() {
      _reenviando = true;
      _erro = null;
    });

    final messenger = ScaffoldMessenger.of(context);

    try {
      await context.read<AuthProvider>().solicitarCodigoDeRecuperacao(widget.email);
      if (!mounted) {
        return;
      }
      _codigoController.clear();
      messenger.showSnackBar(const SnackBar(content: Text("Enviamos um código novo.")));
    } on ApiException catch (e) {
      if (!mounted) {
        return;
      }
      if (e.falhaDeRede) {
        messenger.showSnackBar(SnackBar(content: Text(e.message)));
      } else {
        setState(() => _erro = e.message);
      }
    } on Exception catch (e) {
      debugPrint("Erro inesperado ao reenviar o código: $e");
      if (!mounted) {
        return;
      }
      setState(() => _erro = ApiException.mensagemPadrao(TipoFalha.desconhecido));
    } finally {
      if (mounted) {
        setState(() => _reenviando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text("Redefinir senha")),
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
                    // Neutro de propósito: não confirmamos que a conta existe.
                    Text(
                      "Se houver uma conta com ${widget.email}, enviamos um código de 6 dígitos para esse e-mail.",
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      textAlign: TextAlign.justify,
                    ),
                    const SizedBox(height: 24),

                    AppTextField(
                      rotulo: "Código",
                      controller: _codigoController,
                      icone: Icons.pin_outlined,
                      ajuda: "O código vale por 8 minutos.",
                      keyboardType: TextInputType.number,
                      textCapitalization: TextCapitalization.none,
                      autocorrect: false,
                      maxLength: 6,
                      textInputFormatter: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
                      validator: Validators.codigo,
                      enabled: !_ocupado,
                      autofocus: true,
                      proximoFoco: _senhaFocus,
                    ),
                    const SizedBox(height: 16),

                    AppPasswordField.nova(
                      rotulo: "Nova senha",
                      controller: _senhaController,
                      focusNode: _senhaFocus,
                      enabled: !_ocupado,
                      aoEnviar: _redefinir,
                    ),

                    if (_erro != null) ...[const SizedBox(height: 8), ErrorMessage(_erro!)],

                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _ocupado ? null : _redefinir,
                      child: _redefinindo
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text("Redefinir senha"),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _ocupado ? null : _reenviar,
                      child: _reenviando
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text("Reenviar código"),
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
