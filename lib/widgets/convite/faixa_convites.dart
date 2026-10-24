import "package:flutter/material.dart";
import "package:provider/provider.dart";

import "package:allypay_app/providers/convites_provider.dart";

/// Entrada para os convites, no topo da lista de grupos.
///
/// Fica **fora** do estado da lista de propósito: quem foi convidado e ainda
/// não aceitou nada costuma não ter grupo nenhum, e é justamente nessa tela
/// vazia que o convite precisa aparecer.
class FaixaConvites extends StatelessWidget {
  const FaixaConvites({super.key, required this.aoAbrir});

  final VoidCallback aoAbrir;

  @override
  Widget build(BuildContext context) {
    final quantidade = context.watch<ConvitesProvider>().convites.length;
    if (quantidade == 0) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final cor = theme.colorScheme.primary;
    final texto = quantidade == 1 ? "Você tem 1 convite para um grupo" : "Você tem $quantidade convites para grupos";

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Material(
        color: cor.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: aoAbrir,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                Icon(Icons.mark_email_unread_outlined, size: 20, color: cor),
                const SizedBox(width: 12),
                Expanded(child: Text(texto, style: theme.textTheme.bodyMedium)),
                Icon(Icons.chevron_right, color: cor),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
