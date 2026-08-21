import 'package:flutter/material.dart';

import 'package:allypay_app/model/grupo/grupo.dart';
import 'package:allypay_app/widgets/selo_pendente.dart';

class ItemGrupo extends StatelessWidget {
  const ItemGrupo({
    super.key,
    required this.grupo,
    required this.usuarioId,
    this.onTap,
    this.aoReenviar,
  });

  final Grupo grupo;
  final int? usuarioId;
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
              CircleAvatar(
                radius: 22,
                backgroundColor: theme.colorScheme.primary.withValues(
                  alpha: 0.15,
                ),
                child: Icon(
                  Icons.groups_rounded,
                  color: theme.colorScheme.primary,
                ),
              ),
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
              if (onTap != null)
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
