import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/models/saved_account.dart';
import 'auth_provider.dart';

/// Tela de login, com três modos:
///
/// - **sessão salva**: há tokens no aparelho → card "toque para entrar", sem
///   pedir senha (é a sessão que autentica, não a senha);
/// - **conta lembrada**: sabemos quem é, mas não há sessão (ex.: depois de sair)
///   → card + campo de senha;
/// - **completo**: e-mail e senha (primeiro acesso ou "entrar com outra conta").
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
  bool _senhaVisivel = false;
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

    final erro = await context.read<AuthProvider>().entrarComSessaoSalva();

    if (!mounted) return;
    // Sucesso → o redirect do router leva para o app.
    if (erro != null) setState(() => _erro = erro);
  }

  /// Entrada com senha (com ou sem e-mail visível).
  Future<void> _entrar({required SavedAccount? conta}) async {
    final usaEmailDaConta = conta != null && !_usarOutraConta;
    setState(() => _erro = null);

    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    final erro = await context.read<AuthProvider>().login(
      email: usaEmailDaConta ? conta.email : _emailCtrl.text.trim(),
      senha: _senhaCtrl.text,
      manterLogin: _manterLogin,
    );

    if (!mounted) return;
    if (erro != null) setState(() => _erro = erro);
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
                        TextFormField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autocorrect: false,
                          decoration: const InputDecoration(
                            labelText: 'E-mail',
                            prefixIcon: Icon(Icons.mail_outline),
                          ),
                          validator: _validarEmail,
                          onFieldSubmitted: (_) => _senhaFocus.requestFocus(),
                        ),
                        const SizedBox(height: 16),
                      ],
                      TextFormField(
                        controller: _senhaCtrl,
                        focusNode: _senhaFocus,
                        obscureText: !_senhaVisivel,
                        textInputAction: TextInputAction.done,
                        decoration: InputDecoration(
                          labelText: 'Senha',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            onPressed: () =>
                                setState(() => _senhaVisivel = !_senhaVisivel),
                            icon: Icon(
                              _senhaVisivel
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                            ),
                            tooltip:
                                _senhaVisivel ? 'Ocultar senha' : 'Mostrar senha',
                          ),
                        ),
                        validator: _validarSenha,
                        onFieldSubmitted: (_) => _entrar(conta: conta),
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
                      _MensagemErro(_erro!),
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

  String? _validarEmail(String? valor) {
    final email = valor?.trim() ?? '';
    if (email.isEmpty) return 'Informe seu e-mail.';
    if (!email.contains('@') || !email.contains('.')) {
      return 'E-mail inválido.';
    }
    return null;
  }

  String? _validarSenha(String? valor) {
    if (valor == null || valor.isEmpty) return 'Informe sua senha.';
    return null;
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

/// Caixa de erro amigável abaixo do formulário.
class _MensagemErro extends StatelessWidget {
  const _MensagemErro(this.mensagem);

  final String mensagem;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, size: 20, color: scheme.onErrorContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              mensagem,
              style: TextStyle(color: scheme.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}
