import "dart:async";

import "package:flutter/material.dart";
import "package:provider/provider.dart";

import "package:go_router/go_router.dart";

import "package:allypay_app/app/router.dart";
import "package:allypay_app/core/network/api_exception.dart";
import "package:allypay_app/providers/auth_provider.dart";
import "package:allypay_app/providers/convites_provider.dart";
import "package:allypay_app/providers/dashboard_provider.dart";
import "package:allypay_app/model/grupo/grupo.dart";
import "package:allypay_app/providers/grupos_provider.dart";
import "package:allypay_app/core/utils/validators.dart";
import "package:allypay_app/widgets/convite/faixa_convites.dart";
import "package:allypay_app/widgets/convite/sininho_convites.dart";
import "package:allypay_app/widgets/erro_carregamento.dart";
import "package:allypay_app/widgets/form_texto_sheet.dart";
import "package:allypay_app/widgets/grupo/lista_grupos.dart";
import "package:allypay_app/widgets/grupo/nenhum_grupo.dart";

class GruposScreen extends StatelessWidget {
  const GruposScreen({super.key});

  Future<void> _atualizar(BuildContext context) async {
    // Convite não tem cache nem chega sozinho: se o push falhou, puxar a lista
    // é como o usuário descobre que foi convidado.
    unawaited(context.read<ConvitesProvider>().carregar());

    try {
      await context.read<GruposProvider>().atualizar();
    } on ApiException catch (e) {
      if (!context.mounted) {
        return;
      }
      _avisar(context, e.message);
    } on Exception catch (e) {
      debugPrint("Erro inesperado ao atualizar os grupos: $e");
      if (!context.mounted) {
        return;
      }
      _avisar(context, ApiException.mensagemPadrao(TipoFalha.desconhecido));
    }
  }

  Future<void> _carregarMais(BuildContext context) async {
    try {
      await context.read<GruposProvider>().carregarMais();
    } on ApiException catch (e) {
      if (!context.mounted) {
        return;
      }
      _avisar(context, e.message);
    } on Exception catch (e) {
      debugPrint("Erro inesperado ao carregar mais grupos: $e");
      if (!context.mounted) {
        return;
      }
      _avisar(context, ApiException.mensagemPadrao(TipoFalha.desconhecido));
    }
  }

  Future<void> _reenviar(BuildContext context, Grupo grupo) async {
    final dashboard = context.read<DashboardProvider>();
    try {
      await context.read<GruposProvider>().reenviar(grupo);
      dashboard.atualizarEmSegundoPlano();
      if (!context.mounted) {
        return;
      }
      _avisar(context, "Grupo enviado.");
    } on ApiException catch (e) {
      if (!context.mounted) {
        return;
      }
      _avisar(context, e.message);
    } on Exception catch (e) {
      debugPrint("Erro inesperado ao reenviar o grupo: $e");
      if (!context.mounted) {
        return;
      }
      _avisar(context, ApiException.mensagemPadrao(TipoFalha.desconhecido));
    }
  }

  Future<void> _criarGrupo(BuildContext context) async {
    final grupos = context.read<GruposProvider>();
    final dashboard = context.read<DashboardProvider>();

    final criou = await FormTextoSheet.mostrar(
      context,
      titulo: "Novo grupo",
      rotulo: "Nome do grupo",
      textoBotao: "Criar grupo",
      icone: Icons.groups_outlined,
      validator: (v) => Validators.obrigatorio(v, "Dê um nome ao grupo."),
      aoConfirmar: (nome) => grupos.criar(nome),
    );

    // A contagem de grupos e o empty state do Início mudaram agora.
    if (criou == true) {
      dashboard.atualizarEmSegundoPlano();
    }
  }

  void _avisar(BuildContext context, String mensagem) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensagem)));
  }

  @override
  Widget build(BuildContext context) {
    final grupos = context.watch<GruposProvider>();
    final usuarioId = context.watch<AuthProvider>().usuario?.id;
    final pronto = grupos.status == GruposStatus.pronto;

    return Scaffold(
      appBar: AppBar(title: const Text("Grupos"), actions: const [SininhoConvites()]),
      // Sem lista na tela (carregando ou erro) o botão não teria o que fazer.
      floatingActionButton: pronto && !grupos.vazio
          ? FloatingActionButton.extended(
              onPressed: () => _criarGrupo(context),
              icon: const Icon(Icons.add),
              label: const Text("Novo grupo"),
            )
          : null,
      // A faixa fica por cima do estado da lista: quem acabou de ser convidado
      // normalmente não tem grupo nenhum, e é na tela vazia que ela precisa
      // aparecer.
      body: Column(
        children: [
          FaixaConvites(aoAbrir: () => context.goNamed(AppRoutes.convites)),
          Expanded(child: _lista(context, grupos, usuarioId)),
        ],
      ),
    );
  }

  Widget _lista(BuildContext context, GruposProvider grupos, int? usuarioId) {
    return switch (grupos.status) {
      GruposStatus.carregando => const Center(child: CircularProgressIndicator()),
      GruposStatus.erro => ErroCarregamento(
        erro: grupos.erro!,
        tituloPadrao: "Não foi possível carregar seus grupos",
        aoTentarNovamente: () => context.read<GruposProvider>().carregar(),
      ),
      GruposStatus.pronto => RefreshIndicator(
        onRefresh: () => _atualizar(context),
        child: grupos.vazio
            ? NenhumGrupo(aoCriar: () => _criarGrupo(context))
            : ListaGrupos(
                grupos: grupos.grupos,
                usuarioId: usuarioId,
                temMais: grupos.temMais,
                carregandoMais: grupos.carregandoMais,
                aoCarregarMais: () => _carregarMais(context),
                aoAbrir: (grupo) => context.goNamed(
                  AppRoutes.grupoDetalhe,
                  pathParameters: {AppRoutes.grupoIdParam: "${grupo.idLocal}"},
                ),
                aoReenviar: (grupo) => _reenviar(context, grupo),
                saldoDe: (grupo) => grupos.saldoDe(grupo.idLocal),
              ),
      ),
    };
  }
}
