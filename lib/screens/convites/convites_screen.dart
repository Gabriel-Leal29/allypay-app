import "package:flutter/material.dart";
import "package:provider/provider.dart";

import "package:allypay_app/core/network/api_exception.dart";
import "package:allypay_app/model/convite/convite.dart";
import "package:allypay_app/providers/convites_provider.dart";
import "package:allypay_app/providers/dashboard_provider.dart";
import "package:allypay_app/providers/grupos_provider.dart";
import "package:allypay_app/widgets/convite/item_convite.dart";
import "package:allypay_app/widgets/empty_state.dart";
import "package:allypay_app/widgets/erro_carregamento.dart";

/// Convites recebidos. Separada da lista de grupos porque é o destino do push
/// e porque aceitar é uma decisão, não uma navegação.
class ConvitesScreen extends StatelessWidget {
  const ConvitesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final convites = context.watch<ConvitesProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text("Convites")),
      body: switch (convites.status) {
        ConvitesStatus.carregando => const Center(child: CircularProgressIndicator()),
        ConvitesStatus.erro => ErroCarregamento(
          erro: convites.erro!,
          tituloPadrao: "Não foi possível carregar seus convites",
          aoTentarNovamente: () => context.read<ConvitesProvider>().carregar(),
        ),
        ConvitesStatus.pronto => RefreshIndicator(
          onRefresh: () => _atualizar(context),
          child: convites.vazio ? const _NenhumConvite() : _Lista(convites: convites.convites),
        ),
      },
    );
  }

  Future<void> _atualizar(BuildContext context) async {
    try {
      await context.read<ConvitesProvider>().atualizar();
    } on ApiException catch (e) {
      if (context.mounted) {
        _avisar(context, e.message);
      }
    } on Exception catch (e) {
      debugPrint("Erro inesperado ao atualizar os convites: $e");
      if (context.mounted) {
        _avisar(context, ApiException.mensagemPadrao(TipoFalha.desconhecido));
      }
    }
  }
}

class _Lista extends StatelessWidget {
  const _Lista({required this.convites});

  final List<Convite> convites;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ConvitesProvider>();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final convite in convites) ...[
          ItemConvite(
            convite: convite,
            respondendo: provider.estaRespondendo(convite.id),
            aoAceitar: () => _aceitar(context, convite),
            aoRecusar: () => _recusar(context, convite),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Future<void> _aceitar(BuildContext context, Convite convite) async {
    final convites = context.read<ConvitesProvider>();
    final grupos = context.read<GruposProvider>();
    final dashboard = context.read<DashboardProvider>();

    try {
      await convites.aceitar(convite);
      // A pessoa acabou de entrar num grupo que o aparelho nem conhece: sem
      // baixar de novo, a lista continuaria sem ele.
      await grupos.atualizar();
      dashboard.atualizarEmSegundoPlano();

      if (context.mounted) {
        _avisar(context, "Você entrou no grupo ${convite.grupoNome}.");
      }
    } on ApiException catch (e) {
      if (context.mounted) {
        _avisar(context, e.message);
      }
    } on Exception catch (e) {
      debugPrint("Erro inesperado ao aceitar o convite: $e");
      if (context.mounted) {
        _avisar(context, ApiException.mensagemPadrao(TipoFalha.desconhecido));
      }
    }
  }

  Future<void> _recusar(BuildContext context, Convite convite) async {
    final convites = context.read<ConvitesProvider>();

    try {
      await convites.recusar(convite);
      if (context.mounted) {
        _avisar(context, "Convite recusado.");
      }
    } on ApiException catch (e) {
      if (context.mounted) {
        _avisar(context, e.message);
      }
    } on Exception catch (e) {
      debugPrint("Erro inesperado ao recusar o convite: $e");
      if (context.mounted) {
        _avisar(context, ApiException.mensagemPadrao(TipoFalha.desconhecido));
      }
    }
  }
}

// Rolável para o pull-to-refresh valer também na tela vazia.
class _NenhumConvite extends StatelessWidget {
  const _NenhumConvite();

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            icon: Icons.mark_email_read_outlined,
            titulo: "Nenhum convite esperando",
            mensagem:
                "Quando alguém convidar você para um grupo, o convite aparece "
                "aqui — e também chega como notificação.",
          ),
        ),
      ],
    );
  }
}

void _avisar(BuildContext context, String mensagem) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensagem)));
}
