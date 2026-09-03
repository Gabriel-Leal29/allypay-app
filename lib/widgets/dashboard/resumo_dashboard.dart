import 'package:flutter/material.dart';

import 'package:allypay_app/app/theme/app_colors.dart';
import 'package:allypay_app/core/utils/formatters.dart';
import 'package:allypay_app/model/dashboard/dashboard_resumo.dart';
import 'package:allypay_app/widgets/card_numero.dart';
import 'package:allypay_app/widgets/card_saldo.dart';
import 'package:allypay_app/widgets/dashboard/sem_despesas.dart';
import 'package:allypay_app/widgets/despesa/item_despesa.dart';

/// Corpo do dashboard quando há dados: saldo, números do período e as últimas
/// despesas.
class ResumoDashboard extends StatelessWidget {
  const ResumoDashboard({
    super.key,
    required this.resumo,
    required this.usuarioId,
    this.aoVerGrupos,
  });

  final DashboardResumo resumo;
  final int? usuarioId;
  final VoidCallback? aoVerGrupos;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semanticas = theme.extension<SemanticColors>()!;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        CardSaldo(saldo: resumo.saldoGeral),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: CardNumero(
                rotulo: 'A receber',
                texto: Formatters.dinheiro(resumo.totalAReceber),
                icone: Icons.south_west,
                cor: semanticas.aReceber,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: CardNumero(
                rotulo: 'A pagar',
                texto: Formatters.dinheiro(resumo.totalAPagar),
                icone: Icons.north_east,
                cor: semanticas.aPagar,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Chips, e não cards: total gasto e número de grupos são contexto, não
        // a informação principal da tela.
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _ChipInfo(
              icone: Icons.receipt_long_outlined,
              rotulo: 'Total gasto',
              valor: Formatters.dinheiro(resumo.totalGasto),
            ),
            _ChipInfo(
              icone: Icons.groups_outlined,
              rotulo: resumo.quantidadeGrupos == 1 ? 'grupo' : 'grupos',
              valor: '${resumo.quantidadeGrupos}',
              valorPrimeiro: true,
            ),
          ],
        ),
        const SizedBox(height: 24),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Text(
                'Últimas despesas',
                style: theme.textTheme.titleMedium,
              ),
            ),
            if (aoVerGrupos != null)
              TextButton(
                onPressed: aoVerGrupos,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Ver grupos'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (resumo.ultimasDespesas.isEmpty)
          const SemDespesas()
        else
          for (final despesa in resumo.ultimasDespesas) ...[
            ItemDespesa(despesa: despesa, usuarioId: usuarioId),
            const SizedBox(height: 8),
          ],
      ],
    );
  }
}

class _ChipInfo extends StatelessWidget {
  const _ChipInfo({
    required this.icone,
    required this.rotulo,
    required this.valor,
    this.valorPrimeiro = false,
  });

  final IconData icone;
  final String rotulo;
  final String valor;

  /// "3 grupos" lê melhor que "grupos 3".
  final bool valorPrimeiro;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fraco = theme.textTheme.labelMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final forte = theme.textTheme.labelMedium?.copyWith(
      color: theme.colorScheme.onSurface,
      fontWeight: FontWeight.w700,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, size: 15, color: theme.colorScheme.primary),
          const SizedBox(width: 6),
          if (valorPrimeiro) ...[
            Text(valor, style: forte),
            const SizedBox(width: 4),
            Text(rotulo, style: fraco),
          ] else ...[
            Text(rotulo, style: fraco),
            const SizedBox(width: 6),
            Text(valor, style: forte),
          ],
        ],
      ),
    );
  }
}
