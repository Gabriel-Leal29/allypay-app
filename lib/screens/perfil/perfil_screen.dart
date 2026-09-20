import "package:flutter/material.dart";
import "package:image_picker/image_picker.dart";
import "package:provider/provider.dart";

import "package:allypay_app/core/network/api_exception.dart";
import "package:allypay_app/core/utils/validators.dart";
import "package:allypay_app/model/auth/usuario.dart";
import "package:allypay_app/providers/auth_provider.dart";
import "package:allypay_app/providers/conexao_provider.dart";
import "package:allypay_app/widgets/form_texto_sheet.dart";
import "package:allypay_app/widgets/perfil/acoes_foto_sheet.dart";
import "package:allypay_app/widgets/perfil/cabecalho_perfil.dart";
import "package:allypay_app/widgets/perfil/excluir_conta_sheet.dart";
import "package:allypay_app/widgets/perfil/form_senha_sheet.dart";

class PerfilScreen extends StatefulWidget {
  const PerfilScreen({super.key});

  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen> {
  bool _enviandoFoto = false;

  /// Alterar dados do usuário exige rede (decisão do projeto): o perfil não
  /// entra na fila de sincronização. O aviso vem antes de abrir o formulário
  /// para o usuário não digitar à toa.
  bool _bloqueadoOffline() {
    if (!context.read<ConexaoProvider>().offline) {
      return false;
    }
    _avisar("Você precisa de internet para alterar seus dados.");
    return true;
  }

  Future<void> _editarNome(Usuario usuario) async {
    if (_bloqueadoOffline()) {
      return;
    }

    final auth = context.read<AuthProvider>();
    final salvou = await FormTextoSheet.mostrar(
      context,
      titulo: "Editar nome",
      rotulo: "Seu nome",
      textoBotao: "Salvar",
      icone: Icons.person_outline,
      valorInicial: usuario.nome,
      validator: Validators.nome,
      // O sheet mostra o erro inline e só fecha quando a API aceita.
      aoConfirmar: auth.editarNome,
    );

    if (salvou == true && mounted) {
      _avisar("Nome atualizado.");
    }
  }

  /// A API revoga todas as sessões ao trocar a senha. O access token ainda
  /// valeria por até 1h, então sem deslogar aqui o usuário seria expulso de
  /// surpresa no meio do uso. Avisamos primeiro, deslogamos depois.
  Future<void> _trocarSenha() async {
    if (_bloqueadoOffline()) {
      return;
    }

    final auth = context.read<AuthProvider>();
    final trocou = await FormSenhaSheet.mostrar(
      context,
      aoConfirmar: (senhaAtual, senhaNova) => auth.alterarSenha(senhaAtual: senhaAtual, senhaNova: senhaNova),
    );

    if (trocou != true || !mounted) {
      return;
    }

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text("Senha alterada"),
        content: const Text(
          "Por segurança, todas as sessões foram encerradas. "
          "Entre novamente com a senha nova.",
          textAlign: TextAlign.justify,
        ),
        actions: [FilledButton(onPressed: () => Navigator.pop(context), child: const Text("Entendi"))],
      ),
    );

    // A conta salva sobrevive ao logout: o card do login continua lá.
    if (mounted) {
      await auth.logout();
    }
  }

  Future<void> _alterarFoto(Usuario usuario) async {
    if (_enviandoFoto || _bloqueadoOffline()) {
      return;
    }

    final acao = await AcoesFotoSheet.mostrar(context, temFoto: usuario.fotoUrl != null);
    if (acao == null || !mounted) {
      return;
    }

    final auth = context.read<AuthProvider>();
    setState(() => _enviandoFoto = true);

    try {
      if (acao == AcaoFoto.remover) {
        await auth.removerFoto();
        if (mounted) {
          _avisar("Foto removida.");
        }
        return;
      }

      // O servidor redimensiona para 256x256, mas encolher aqui deixa o upload
      // muito mais rápido no 4G — e longe do limite de 8 MB da API.
      final imagem = await ImagePicker().pickImage(
        source: acao == AcaoFoto.camera ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (imagem == null) {
        return;
      } // o usuário desistiu

      await auth.enviarFoto(imagem.path);
      if (mounted) {
        _avisar("Foto atualizada.");
      }
    } on ApiException catch (e) {
      if (mounted) {
        _avisar(e.message);
      }
    } on Exception catch (e) {
      debugPrint("Erro inesperado ao alterar a foto: $e");
      if (mounted) {
        _avisar(ApiException.mensagemPadrao(TipoFalha.desconhecido));
      }
    } finally {
      if (mounted) {
        setState(() => _enviandoFoto = false);
      }
    }
  }

  Future<void> _sair() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Sair da conta?"),
        content: const Text("Você precisará entrar novamente para usar o app.", textAlign: TextAlign.justify),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancelar")),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text("Sair")),
        ],
      ),
    );

    if (confirmar != true || !mounted) {
      return;
    }
    // O redirect do router leva de volta ao login ao mudar o status.
    await context.read<AuthProvider>().logout();
  }

  Future<void> _excluirConta() async {
    if (_bloqueadoOffline()) {
      return;
    }

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Excluir sua conta?"),
        content: const Text(
          "Seus dados pessoais são apagados e esta conta deixa de existir — "
          "não dá para voltar atrás.\n\n"
          "As despesas e acertos que você dividiu continuam nos grupos, para "
          "as contas dos outros participantes não mudarem. Grupos em que você "
          "era a única pessoa são encerrados.",
          textAlign: TextAlign.justify,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancelar")),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            child: const Text("Continuar"),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted) {
      return;
    }

    final auth = context.read<AuthProvider>();
    // O sheet mostra o erro inline e só fecha quando a API aceita.
    final excluiu = await ExcluirContaSheet.mostrar(context, aoConfirmar: auth.excluirConta);

    // O redirect do router leva ao login: a sessão morreu junto com a conta.
    if (excluiu == true && mounted) {
      _avisar("Conta excluída.");
    }
  }

  void _avisar(String mensagem) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mensagem)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final usuario = context.watch<AuthProvider>().usuario;

    return Scaffold(
      appBar: AppBar(title: const Text("Perfil")),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SizedBox(height: 8),
          CabecalhoPerfil(
            usuario: usuario,
            enviandoFoto: _enviandoFoto,
            aoTocarNaFoto: usuario == null ? null : () => _alterarFoto(usuario),
          ),
          const SizedBox(height: 24),
          const _TituloSecao("Conta"),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: const Text("Nome"),
                  subtitle: Text(usuario?.nome ?? "—"),
                  trailing: const Icon(Icons.chevron_right),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  onTap: usuario == null ? null : () => _editarNome(usuario),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.photo_camera_outlined),
                  title: const Text("Foto de perfil"),
                  subtitle: Text(usuario?.fotoUrl == null ? "Nenhuma foto" : "Foto definida"),
                  trailing: const Icon(Icons.chevron_right),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  onTap: usuario == null ? null : () => _alterarFoto(usuario),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.lock_outline),
                  title: const Text("Senha"),
                  subtitle: const Text("Alterar a senha de acesso"),
                  trailing: const Icon(Icons.chevron_right),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  onTap: _trocarSenha,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.tonalIcon(
            onPressed: _sair,
            icon: const Icon(Icons.logout),
            label: const Text("Sair da conta"),
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.error.withValues(alpha: 0.12),
              foregroundColor: theme.colorScheme.error,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _excluirConta,
            icon: const Icon(Icons.delete_forever_outlined, size: 20),
            label: const Text("Excluir conta"),
            style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
          ),
          const SizedBox(height: 12),
          Text(
            "AllyPay App",
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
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
        style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant, letterSpacing: 0.8),
      ),
    );
  }
}
