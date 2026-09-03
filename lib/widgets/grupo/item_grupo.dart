import 'package:flutter/material.dart';

import 'package:allypay_app/app/theme/app_colors.dart';
import 'package:allypay_app/core/utils/formatters.dart';
import 'package:allypay_app/model/grupo/grupo.dart';
import 'package:allypay_app/widgets/avatar_iniciais.dart';
import 'package:allypay_app/widgets/selo_pendente.dart';

class ItemGrupo extends StatelessWidget {
  const ItemGrupo({
    super.key,
    required this.grupo,
    required this.usuarioId,
    this.saldo,
    this.onTap,
    this.aoReenviar,
  });

  final Grupo grupo;
  final int? usuarioId;

  /// Saldo do usuário neste grupo. `null` enquanto a conta não terminou.
  final double? saldo;

  final VoidCallback? onTap;

  /// Tentar subir de novo este grupo. Só aparece quando ele está pendente.
  final VoidCallback? aoReenviar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = grupo.participantes.length;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Quem está no grupo importa mais que um ícone de grupo genérico.
              // Grupo recém-criado offline ainda não tem participantes: aí o
              // ícone volta, para o card não ficar com um buraco.
              if (grupo.participantes.isEmpty)
                CircleAvatar(
                  radius: 22,
                  backgroundColor: theme.colorScheme.primary.withValues(
                    alpha: 0.15,
                  ),
                  child: Icon(
                    Icons.groups_rounded,
                    color: theme.colorScheme.primary,
                  ),
                )
              else
                PilhaAvatares(usuarios: grupo.participantes),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            grupo.nomeGrupo,
                            style: theme.textTheme.titleMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (grupo.ehDono(usuarioId)) ...[
                          const SizedBox(width: 8),
                          const _SeloDono(),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      total == 1 ? '1 participante' : '$total participantes',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (grupo.pendente) ...[
                      const SizedBox(height: 4),
                      SeloPendente(aoReenviar: aoReenviar),
                    ],
                  ],
                ),
              ),
              // O chip ocupa o lugar do chevron: diz onde você está no grupo,
              // que é mais útil que uma seta indicando o óbvio.
              if (saldo != null)
                _ChipSaldo(saldo: saldo!)
              else if (onTap != null)
                Icon(
                  Icons.chevron_right,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Quanto você tem a receber ou a pagar neste grupo.
class _ChipSaldo extends StatelessWidget {
  const _ChipSaldo({required this.saldo});

  final double saldo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semanticas = theme.extension<SemanticColors>()!;

    // Centavos de arredondamento não podem virar "você deve R$ 0,00".
    final quitado = saldo.abs() < 0.01;
    final aReceber = saldo > 0;

    final cor = quitado
        ? theme.colorScheme.onSurfaceVariant
        : (aReceber ? semanticas.aReceber : semanticas.aPagar);

    final texto = quitado
        ? 'Quitado'
        : '${aReceber ? '+' : '−'}${Formatters.dinheiro(saldo.abs())}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        texto,
        style: theme.textTheme.labelMedium?.copyWith(
          color: cor,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _SeloDono extends StatelessWidget {
  const _SeloDono();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        'Você é o dono',
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
