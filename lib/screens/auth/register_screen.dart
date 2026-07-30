import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:allypay_app/app/router.dart';
import 'package:allypay_app/core/network/api_exception.dart';
import 'package:allypay_app/core/utils/validators.dart';
import 'package:allypay_app/providers/auth_provider.dart';
import 'package:allypay_app/widgets/error_message.dart';
import 'package:allypay_app/widgets/forms/app_password_field.dart';
import 'package:allypay_app/widgets/forms/app_text_field.dart';

/// Cadastro: nome, e-mail e senha. Em caso de sucesso o usuário já entra —
/// quem cuida disso é o [AuthProvider.cadastrar].
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nomeCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _senhaCtrl = TextEditingController();
  final _emailFocus = FocusNode();
  final _senhaFocus = FocusNode();

  String? _erro;

  @override
  void dispose() {
    _nomeCtrl.dispose();
    _emailCtrl.dispose();
    _senhaCtrl.dispose();
    _emailFocus.dispose();
    _senhaFocus.dispose();
    super.dispose();
  }

  Future<void> _cadastrar() async {
    setState(() => _erro = null);

    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    try {
      // Sucesso → o redirect do router leva para o app.
      await context.read<AuthProvider>().cadastrar(
        nome: _nomeCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        senha: _senhaCtrl.text,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      // Falha de conexão não é culpa do que o usuário digitou: vira aviso
      // passageiro, e não uma caixa vermelha no formulário.
      if (e.falhaDeRede) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
        return;
      }
      setState(() => _erro = e.message);
    } on Exception catch (e) {
      // Não veio da API (um plugin, o secure storage): mensagem genérica na
      // tela e o rastro no log.
      debugPrint('Erro inesperado no cadastro: $e');
      if (!mounted) return;
      setState(
        () => _erro = ApiException.mensagemPadrao(TipoFalha.desconhecido),
      );
    }
  }

  void _irParaLogin() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entrando = context.watch<AuthProvider>().entrando;

    return Scaffold(
      appBar: AppBar(title: const Text('Criar conta')),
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
                      'Só o essencial para começar a dividir despesas.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 24),

                    AppTextField(
                      rotulo: 'Nome',
                      controller: _nomeCtrl,
                      icone: Icons.person_outline,
                      textCapitalization: TextCapitalization.words,
                      validator: (v) =>
                          Validators.obrigatorio(v, 'Informe seu nome.'),
                      proximoFoco: _emailFocus,
                    ),
                    const SizedBox(height: 16),
                    AppTextField.email(
                      controller: _emailCtrl,
                      focusNode: _emailFocus,
                      proximoFoco: _senhaFocus,
                    ),
                    const SizedBox(height: 16),
                    AppPasswordField.nova(
                      controller: _senhaCtrl,
                      focusNode: _senhaFocus,
                      aoEnviar: _cadastrar,
                    ),

                    if (_erro != null) ...[
                      const SizedBox(height: 8),
                      ErrorMessage(_erro!),
                    ],

                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: entrando ? null : _cadastrar,
                      child: entrando
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Criar conta'),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: entrando ? null : _irParaLogin,
                      child: const Text('Já tenho conta'),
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
