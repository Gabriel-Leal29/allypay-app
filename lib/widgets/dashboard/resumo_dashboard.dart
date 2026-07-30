import 'package:flutter/material.dart';

import 'package:allypay_app/app/theme/app_colors.dart';
import 'package:allypay_app/core/utils/formatters.dart';
import 'package:allypay_app/model/dashboard/dashboard_resumo.dart';
import 'package:allypay_app/widgets/despesa/item_despesa.dart';
import 'package:allypay_app/widgets/dashboard/card_numero.dart';
import 'package:allypay_app/widgets/dashboard/card_saldo.dart';
import 'package:allypay_app/widgets/dashboard/sem_despesas.dart';

/// Corpo do dashboard quando há dados: saldo, números do período e as últimas
/// despesas.
class ResumoDashboard extends StatelessWidget {
  const ResumoDashboard({
    super.key,
    required this.resumo,
    required this.usuarioId,
  });

  final DashboardResumo resumo;
  final int? usuarioId;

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
        Row(
          children: [
            Expanded(
              child: CardNumero(
                rotulo: 'Total gasto',
                texto: Formatters.dinheiro(resumo.totalGasto),
                icone: Icons.receipt_long_outlined,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: CardNumero(
                rotulo: resumo.quantidadeGrupos == 1 ? 'Grupo' : 'Grupos',
                texto: '${resumo.quantidadeGrupos}',
                icone: Icons.groups_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text('Últimas despesas', style: theme.textTheme.titleMedium),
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
