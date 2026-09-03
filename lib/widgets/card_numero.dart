import 'package:flutter/material.dart';

/// Card pequeno de um número do resumo (rótulo + valor já formatado).
class CardNumero extends StatelessWidget {
  const CardNumero({
    super.key,
    required this.rotulo,
    required this.texto,
    required this.icone,
    this.cor,
  });

  final String rotulo;
  final String texto;
  final IconData icone;

  /// Sem cor = número neutro; verde/vermelho só para "a receber"/"a pagar".
  final Color? cor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      // Fundo tingido na cor semântica: "a receber" e "a pagar" se distinguem
      // de relance, sem precisar ler o rótulo.
      color: cor?.withValues(alpha: 0.12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icone, size: 18, color: cor ?? theme.colorScheme.primary),
            const SizedBox(height: 8),
            Text(
              rotulo,
              style: theme.textTheme.labelMedium?.copyWith(
                color: cor ?? theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 2),
            // Valores longos (R$ 12.345,67) encolhem em vez de estourar o card.
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                texto,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: cor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
