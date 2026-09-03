import 'package:flutter/material.dart';

import 'package:allypay_app/app/theme/app_colors.dart';
import 'package:allypay_app/core/utils/formatters.dart';

/// Cartão de destaque do dashboard: o saldo somado de todos os grupos.
class CardSaldo extends StatelessWidget {
  const CardSaldo({super.key, required this.saldo});

  final double saldo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semanticas = theme.extension<SemanticColors>()!;

    // Centavos de arredondamento não podem virar "você deve R$ 0,00".
    final quitado = saldo.abs() < 0.01;
    final aReceber = saldo > 0;

    final cor = quitado
        ? theme.colorScheme.onSurface
        : (aReceber ? semanticas.aReceber : semanticas.aPagar);

    final explicacao = quitado
        ? 'Ninguém te deve e você não deve a ninguém.'
        : (aReceber
              ? 'No azul — você tem mais a receber do que a pagar.'
              : 'No vermelho — você deve mais do que tem a receber.');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  quitado
                      ? Icons.check_circle_outline
                      : (aReceber ? Icons.trending_up : Icons.trending_down),
                  color: cor,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Saldo geral · todos os grupos'.toUpperCase(),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      letterSpacing: 0.8,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                quitado
                    ? Formatters.dinheiro(0)
                    : '${aReceber ? '+' : '−'}${Formatters.dinheiro(saldo.abs())}',
                style: theme.textTheme.displaySmall?.copyWith(
                  color: cor,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              explicacao,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
