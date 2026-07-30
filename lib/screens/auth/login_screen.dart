import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:allypay_app/app/router.dart';
import 'package:allypay_app/core/network/api_exception.dart';
import 'package:allypay_app/model/auth/saved_account.dart';
import 'package:allypay_app/providers/auth_provider.dart';
import 'package:allypay_app/widgets/error_message.dart';
import 'package:allypay_app/widgets/forms/app_password_field.dart';
import 'package:allypay_app/widgets/forms/app_text_field.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _senhaCtrl = TextEditingController();
  final _senhaFocus = FocusNode();

  bool _manterLogin = true;
  bool _usarOutraConta = false;
  String? _erro;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _senhaCtrl.dispose();
    _senhaFocus.dispose();
    super.dispose();
  }

  /// Entrada sem senha, usando a sessão guardada.
  Future<void> _entrarComSessao() async {
    setState(() => _erro = null);

    try {
      // Sucesso → o redirect do router leva para o app.
      await context.read<AuthProvider>().entrarComSessaoSalva();
    } on ApiException catch (e) {
      _mostrarErro(e);
    } on Exception catch (e) {
      _mostrarErroInesperado(e);
    }
  }

  /// Entrada com senha (com ou sem e-mail visível).
  Future<void> _entrar({required SavedAccount? conta}) async {
    final usaEmailDaConta = conta != null && !_usarOutraConta;
    setState(() => _erro = null);

    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    try {
      await context.read<AuthProvider>().login(
        email: usaEmailDaConta ? conta.email : _emailCtrl.text.trim(),
        senha: _senhaCtrl.text,
        manterLogin: _manterLogin,
      );
    } on ApiException catch (e) {
      _mostrarErro(e);
    } on Exception catch (e) {
      _mostrarErroInesperado(e);
    }
  }

  /// Falha de conexão não é culpa do que o usuário digitou: vira aviso
  /// passageiro. O resto (senha errada, e-mail inválido) fica no formulário.
  void _mostrarErro(ApiException erro) {
    if (!mounted) return;
    if (erro.falhaDeRede) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(erro.message)));
      return;
    }
    setState(() => _erro = erro.message);
  }

  /// Falha que não veio da API (um plugin, o secure storage): sem mensagem
  /// amigável para dar, então mostramos a genérica e deixamos o rastro no log.
  void _mostrarErroInesperado(Exception erro) {
    debugPrint('Erro inesperado no login: $erro');
    if (!mounted) return;
    setState(() => _erro = ApiException.mensagemPadrao(TipoFalha.desconhecido));
  }

  void _entrarComOutraConta() {
    setState(() {
      _usarOutraConta = true;
      _erro = null;
      _emailCtrl.clear();
      _senhaCtrl.clear();
    });
  }

  Future<void> _esquecerConta() async {
    await context.read<AuthProvider>().esquecerConta();
    if (!mounted) return;
    setState(() {
      _usarOutraConta = false;
      _erro = null;
      _emailCtrl.clear();
      _senhaCtrl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final conta = auth.contaSalva;

    // Sessão guardada → entra só com o toque. Sem sessão, o card vira atalho
    // para a senha.
    final modoSessao = conta != null && auth.temSessaoSalva && !_usarOutraConta;
    final modoContaLembrada =
        conta != null && !auth.temSessaoSalva && !_usarOutraConta;
    final mostrarCard = modoSessao || modoContaLembrada;

    return Scaffold(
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
                    const _Marca(),
                    const SizedBox(height: 32),

                    if (mostrarCard) ...[
                      _ContaSalvaCard(
                        conta: conta,
                        chamada: modoSessao
                            ? 'Toque para entrar'
                            : 'Digite sua senha para entrar',
                        carregando: modoSessao && auth.entrando,
                        onTap: modoSessao
                            ? _entrarComSessao
                            : () => _senhaFocus.requestFocus(),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // No modo sessão o card é o próprio botão: nada de senha.
                    if (!modoSessao) ...[
                      if (!modoContaLembrada) ...[
                        AppTextField.email(
                          controller: _emailCtrl,
                          proximoFoco: _senhaFocus,
                        ),
                        const SizedBox(height: 16),
                      ],
                      AppPasswordField(
                        controller: _senhaCtrl,
                        focusNode: _senhaFocus,
                        aoEnviar: () => _entrar(conta: conta),
                      ),
                      const SizedBox(height: 8),
                      CheckboxListTile(
                        value: _manterLogin,
                        onChanged: (v) =>
                            setState(() => _manterLogin = v ?? false),
                        title: const Text('Manter login salvo'),
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                      ),
                    ],

                    if (_erro != null) ...[
                      const SizedBox(height: 8),
                      ErrorMessage(_erro!),
                    ],

                    if (!modoSessao) ...[
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed:
                            auth.entrando ? null : () => _entrar(conta: conta),
                        child: auth.entrando
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('Entrar'),
                      ),
                      TextButton(
                        onPressed: auth.entrando
                            ? null
                            : () => context.pushNamed(AppRoutes.registro),
                        child: const Text('Criar conta'),
                      ),
                    ],

                    if (mostrarCard) ...[
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: auth.entrando ? null : _entrarComOutraConta,
                        child: const Text('Entrar com outra conta'),
                      ),
                      TextButton(
                        onPressed: auth.entrando ? null : _esquecerConta,
                        child: const Text('Esquecer esta conta'),
                      ),
                    ],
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

/// Cabeçalho com a identidade da marca (âmbar).
class _Marca extends StatelessWidget {
  const _Marca();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.account_balance_wallet_rounded,
            size: 40,
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 16),
        Text('AllyPay', style: theme.textTheme.headlineMedium),
        const SizedBox(height: 4),
        Text(
          'Divida despesas sem complicação',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Card da conta lembrada no aparelho. Com sessão salva ele é o próprio botão
/// de entrar; sem sessão, é um atalho para o campo de senha.
class _ContaSalvaCard extends StatelessWidget {
  const _ContaSalvaCard({
    required this.conta,
    required this.chamada,
    required this.onTap,
    this.carregando = false,
  });

  final SavedAccount conta;
  final String chamada;
  final VoidCallback onTap;
  final bool carregando;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        onTap: carregando ? null : onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
                child: Text(
                  conta.inicial,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      conta.nome,
                      style: theme.textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      conta.email,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      chamada,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (carregando)
                const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                Icon(
                  Icons.chevron_right,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
