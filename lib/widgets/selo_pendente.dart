import 'package:flutter/material.dart';

/// Marca de "ainda não subiu para o servidor", com o atalho de tentar de novo.
class SeloPendente extends StatelessWidget {
  const SeloPendente({super.key, this.aoReenviar});

  final VoidCallback? aoReenviar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cor = theme.colorScheme.primary;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.cloud_upload_outlined, size: 14, color: cor),
        const SizedBox(width: 4),
        Text(
          'Aguardando envio',
          style: theme.textTheme.labelSmall?.copyWith(color: cor),
        ),
        if (aoReenviar != null)
          IconButton(
            onPressed: aoReenviar,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            color: cor,
            tooltip: 'Enviar agora',
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.only(left: 4),
            constraints: const BoxConstraints(),
          ),
      ],
    );
  }
}
