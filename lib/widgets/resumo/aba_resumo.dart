import "package:flutter/material.dart";
import "package:provider/provider.dart";

import "package:allypay_app/core/network/api_exception.dart";
import "package:allypay_app/core/utils/formatters.dart";
import "package:allypay_app/model/auth/usuario_resumo.dart";
import "package:allypay_app/model/grupo/divida.dart";
import "package:allypay_app/model/grupo/resumo_grupo.dart";
import "package:allypay_app/providers/pagamentos_provider.dart";
import "package:allypay_app/providers/resumo_provider.dart";
import "package:allypay_app/widgets/card_numero.dart";
import "package:allypay_app/widgets/card_saldo.dart";
import "package:allypay_app/widgets/empty_state.dart";
import "package:allypay_app/widgets/erro_carregamento.dart";
import "package:allypay_app/widgets/resumo/item_divida.dart";
import "package:allypay_app/widgets/resumo/item_saldo.dart";

/// Aba "Resumo": totais, saldo de cada participante e quem paga quem para
/// zerar tudo.
class AbaResumo extends StatelessWidget {
  const AbaResumo({super.key, required this.usuarioId, required this.aoLancarDespesa, this.aoAcertar});

  final int? usuarioId;
  final VoidCallback aoLancarDespesa;

  /// Null enquanto a tela não sabe registrar acerto.
  final ValueChanged<Divida>? aoAcertar;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ResumoProvider>();

    return switch (provider.status) {
      ResumoStatus.carregando => const Center(child: CircularProgressIndicator()),
      ResumoStatus.erro => ErroCarregamento(
        erro: provider.erro!,
        tituloPadrao: "Não foi possível carregar o resumo",
        aoTentarNovamente: () => context.read<ResumoProvider>().carregar(),
      ),
      ResumoStatus.pronto => RefreshIndicator(
        onRefresh: () => _atualizar(context),
        child: _Conteudo(
          resumo: provider.resumo!,
          dividas: provider.dividas,
          usuarioId: usuarioId,
          aoLancarDespesa: aoLancarDespesa,
          aoAcertar: aoAcertar,
        ),
      ),
    };
  }

  Future<void> _atualizar(BuildContext context) async {
    try {
      await context.read<ResumoProvider>().atualizar();
    } on ApiException catch (e) {
      if (!context.mounted) {
        return;
      }
      _avisar(context, e.message);
    } on Exception catch (e) {
      debugPrint("Erro inesperado ao atualizar o resumo: $e");
      if (!context.mounted) {
        return;
      }
      _avisar(context, ApiException.mensagemPadrao(TipoFalha.desconhecido));
    }
  }
}

void _avisar(BuildContext context, String mensagem) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensagem)));
}

class _Conteudo extends StatelessWidget {
  const _Conteudo({
    required this.resumo,
    required this.dividas,
    required this.usuarioId,
    required this.aoLancarDespesa,
    required this.aoAcertar,
  });

  final ResumoGrupo resumo;
  final List<Divida> dividas;
  final int? usuarioId;
  final VoidCallback aoLancarDespesa;
  final ValueChanged<Divida>? aoAcertar;

  /// Conta excluída não tem para onde receber push, e lembrar a si mesmo não
  /// existe. O resto da regra é o `devedoresDe`.
  bool _podeLembrar(UsuarioResumo pessoa, Set<int> meusDevedores) =>
      pessoa.ativo && pessoa.id != usuarioId && meusDevedores.contains(pessoa.id);

  Future<void> _lembrar(BuildContext context, UsuarioResumo devedor) async {
    final provider = context.read<ResumoProvider>();
    if (provider.jaLembrouHoje(devedor.id)) {
      _avisar(context, "Você já lembrou ${devedor.nome} hoje. Amanhã dá para lembrar de novo.");
      return;
    }

    try {
      await provider.lembrar(devedor.id);
      if (!context.mounted) {
        return;
      }
      _avisar(context, "Avisamos ${devedor.nome} sobre o que está em aberto.");
    } on ApiException catch (e) {
      if (!context.mounted) {
        return;
      }
      _avisar(context, e.message);
    } on Exception catch (e) {
      debugPrint("Erro inesperado ao lembrar: $e");
      if (!context.mounted) {
        return;
      }
      _avisar(context, ApiException.mensagemPadrao(TipoFalha.desconhecido));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Sem despesa não há rateio: mostrar R$ 0,00 em tudo não ajuda ninguém.
    if (resumo.semDespesas) {
      return _SemRateio(aoLancarDespesa: aoLancarDespesa);
    }

    final theme = Theme.of(context);
    final meuSaldo = resumo.de(usuarioId);
    final naoContabilizados = context.watch<PagamentosProvider>().naoContabilizados;
    final meusDevedores = Divida.devedoresDe(dividas, usuarioId);
    final lembretes = context.watch<ResumoProvider>();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (meuSaldo != null) ...[CardSaldo(saldo: meuSaldo.saldo), const SizedBox(height: 12)],
        // Sem isso, "paguei e a dívida não abateu" vira um mistério na tela.
        if (naoContabilizados > 0) ...[
          _AvisoNaoContabilizados(quantidade: naoContabilizados),
          const SizedBox(height: 12),
        ],
        Row(
          children: [
            Expanded(
              child: CardNumero(
                rotulo: "Total do grupo",
                texto: Formatters.dinheiro(resumo.totalDespesas),
                icone: Icons.receipt_long_outlined,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: CardNumero(
                rotulo: "Média por pessoa",
                texto: Formatters.dinheiro(resumo.valorPorPessoa),
                icone: Icons.groups_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text("Saldo de cada um", style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final participante in resumo.participantes) ...[
          ItemSaldo(
            participante: participante,
            ehVoce: participante.usuario.id == usuarioId,
            aoLembrar: _podeLembrar(participante.usuario, meusDevedores)
                ? () => _lembrar(context, participante.usuario)
                : null,
            jaLembrouHoje: lembretes.jaLembrouHoje(participante.usuario.id),
            enviandoLembrete: lembretes.estaLembrando(participante.usuario.id),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 16),
        Text("Quem paga quem", style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        if (dividas.isEmpty)
          const _TudoQuitado()
        else ...[
          Text(
            "O caminho mais curto para zerar o grupo.",
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            textAlign: TextAlign.justify,
          ),
          const SizedBox(height: 8),
          for (final divida in dividas) ...[
            ItemDivida(
              divida: divida,
              usuarioId: usuarioId,
              aoAcertar: aoAcertar != null && divida.euPago(usuarioId) ? () => aoAcertar!(divida) : null,
            ),
            const SizedBox(height: 8),
          ],
        ],
      ],
    );
  }
}

class _TudoQuitado extends StatelessWidget {
  const _TudoQuitado();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.check_circle_outline, color: theme.colorScheme.primary, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                "Ninguém deve nada. O grupo está quitado.",
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.justify,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Rolável para o pull-to-refresh valer também na tela vazia.
class _SemRateio extends StatelessWidget {
  const _SemRateio({required this.aoLancarDespesa});

  final VoidCallback aoLancarDespesa;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            icon: Icons.pie_chart_outline,
            titulo: "Nada para dividir ainda",
            mensagem:
                "Assim que a primeira despesa for lançada, o AllyPay mostra "
                "aqui quanto cada um pagou e quem deve para quem.",
            acao: FilledButton.icon(
              onPressed: aoLancarDespesa,
              icon: const Icon(Icons.add),
              label: const Text("Lançar despesa"),
            ),
          ),
        ),
      ],
    );
  }
}

/// Explica por que os saldos podem não bater com o que já foi pago: acerto só
/// entra na conta depois que o recebedor confirma.
class _AvisoNaoContabilizados extends StatelessWidget {
  const _AvisoNaoContabilizados({required this.quantidade});

  final int quantidade;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cor = theme.colorScheme.primary;
    final plural = quantidade == 1 ? "acerto ainda não entrou" : "acertos ainda não entraram";

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cor.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.hourglass_empty_rounded, size: 18, color: cor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              "$quantidade $plural nos saldos — falta o recebedor confirmar.",
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurface),
              textAlign: TextAlign.justify,
            ),
          ),
        ],
      ),
    );
  }
}
