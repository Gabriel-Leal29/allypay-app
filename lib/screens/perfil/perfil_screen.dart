import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:allypay_app/core/utils/validators.dart';
import 'package:allypay_app/model/auth/usuario.dart';
import 'package:allypay_app/providers/auth_provider.dart';
import 'package:allypay_app/providers/conexao_provider.dart';
import 'package:allypay_app/widgets/form_texto_sheet.dart';
import 'package:allypay_app/widgets/perfil/cabecalho_perfil.dart';
import 'package:allypay_app/widgets/perfil/form_senha_sheet.dart';

class PerfilScreen extends StatelessWidget {
  const PerfilScreen({super.key});

  /// Alterar dados do usuário exige rede (decisão do projeto): o perfil não
  /// entra na fila de sincronização. O aviso vem antes de abrir o formulário
  /// para o usuário não digitar à toa.
  Future<void> _editarNome(BuildContext context, Usuario usuario) async {
    if (context.read<ConexaoProvider>().offline) {
      _avisar(context, 'Você precisa de internet para alterar seus dados.');
      return;
    }

    final auth = context.read<AuthProvider>();
    final salvou = await FormTextoSheet.mostrar(
      context,
      titulo: 'Editar nome',
      rotulo: 'Seu nome',
      textoBotao: 'Salvar',
      icone: Icons.person_outline,
      valorInicial: usuario.nome,
      validator: Validators.nome,
      // O sheet mostra o erro inline e só fecha quando a API aceita.
      aoConfirmar: auth.editarNome,
    );

    if (salvou == true && context.mounted) _avisar(context, 'Nome atualizado.');
  }

  /// A API revoga todas as sessões ao trocar a senha
  Future<void> _trocarSenha(BuildContext context) async {
    if (context.read<ConexaoProvider>().offline) {
      _avisar(context, 'Você precisa de internet para alterar seus dados.');
      return;
    }

    final auth = context.read<AuthProvider>();
    final trocou = await FormSenhaSheet.mostrar(
      context,
      aoConfirmar: (senhaAtual, senhaNova) =>
          auth.alterarSenha(senhaAtual: senhaAtual, senhaNova: senhaNova),
    );

    if (trocou != true || !context.mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Senha alterada'),
        content: const Text(
          'Por segurança, todas as sessões foram encerradas. '
          'Entre novamente com a senha nova.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Entendi'),
          ),
        ],
      ),
    );

    // A conta salva sobrevive ao logout: o card do login continua lá.
    if (context.mounted) await auth.logout();
  }

  Future<void> _sair(BuildContext context) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sair da conta?'),
        content: const Text('Você precisará entrar novamente para usar o app.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sair'),
          ),
        ],
      ),
    );

    if (confirmar != true || !context.mounted) return;
    // O redirect do router leva de volta ao login ao mudar o status.
    await context.read<AuthProvider>().logout();
  }

  void _avisar(BuildContext context, String mensagem) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mensagem)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final usuario = context.watch<AuthProvider>().usuario;

    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          CabecalhoPerfil(usuario: usuario),
          const SizedBox(height: 24),
          _TituloSecao('Conta'),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: const Text('Nome'),
                  subtitle: Text(usuario?.nome ?? '—'),
                  trailing: const Icon(Icons.chevron_right),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  onTap: usuario == null
                      ? null
                      : () => _editarNome(context, usuario),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.lock_outline),
                  title: const Text('Senha'),
                  subtitle: const Text('Alterar a senha de acesso'),
                  trailing: const Icon(Icons.chevron_right),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  onTap: () => _trocarSenha(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () => _sair(context),
            icon: const Icon(Icons.logout),
            label: const Text('Sair'),
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
              side: BorderSide(color: theme.colorScheme.error),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TituloSecao extends StatelessWidget {
  const _TituloSecao(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        texto.toUpperCase(),
        style: theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}
