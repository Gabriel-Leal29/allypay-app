import 'package:flutter/material.dart';

import 'package:allypay_app/app/theme/app_colors.dart';
import 'package:allypay_app/core/utils/formatters.dart';
import 'package:allypay_app/model/grupo/resumo_grupo.dart';

/// Como está a conta de uma pessoa: quanto pagou e quanto sobra a receber ou
/// a pagar.
class ItemSaldo extends StatelessWidget {
  const ItemSaldo({
    super.key,
    required this.participante,
    required this.ehVoce,
  });

  final ParticipanteResumo participante;
  final bool ehVoce;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semanticas = theme.extension<SemanticColors>()!;

    final (cor, rotulo) = switch (participante) {
      ParticipanteResumo(quitado: true) => (
        theme.colorScheme.onSurfaceVariant,
        'quitado',
      ),
      ParticipanteResumo(aReceber: true) => (semanticas.aReceber, 'a receber'),
      _ => (semanticas.aPagar, 'deve'),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: theme.colorScheme.onPrimary,
              child: Text(
                participante.usuario.inicial,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ehVoce
                        ? '${participante.usuario.nome} (você)'
                        : participante.usuario.nome,
                    style: theme.textTheme.bodyLarge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'Pagou ${Formatters.dinheiro(participante.pagou)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  Formatters.dinheiro(participante.valorAbsoluto),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: cor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  rotulo,
                  style: theme.textTheme.labelSmall?.copyWith(color: cor),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
