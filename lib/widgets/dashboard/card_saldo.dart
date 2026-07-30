import 'package:flutter/material.dart';

import 'package:allypay_app/app/theme/app_colors.dart';
import 'package:allypay_app/core/utils/formatters.dart';

/// Card de destaque do saldo geral: quanto o usuário tem a receber ou a pagar
/// somando todos os grupos.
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
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  quitado
                      ? 'Tudo quitado'
                      : (aReceber ? 'Você tem a receber' : 'Você deve'),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              Formatters.dinheiro(saldo.abs()),
              style: theme.textTheme.headlineMedium?.copyWith(
                color: cor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
