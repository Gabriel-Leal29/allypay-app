import 'package:flutter/material.dart';

import 'package:allypay_app/app/theme/app_colors.dart';
import 'package:allypay_app/core/utils/formatters.dart';
import 'package:allypay_app/model/grupo/divida.dart';

/// Uma transferência sugerida: "Você paga Bruna R$ 30,00". O botão de acertar
/// só existe quando o devedor é o usuário logado.
class ItemDivida extends StatelessWidget {
  const ItemDivida({
    super.key,
    required this.divida,
    required this.usuarioId,
    this.aoAcertar,
  });

  final Divida divida;
  final int? usuarioId;

  /// Null quando a dívida não é sua para pagar.
  final VoidCallback? aoAcertar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semanticas = theme.extension<SemanticColors>()!;

    final euPago = divida.euPago(usuarioId);
    final euRecebo = divida.euRecebo(usuarioId);

    final cor = euPago
        ? semanticas.aPagar
        : (euRecebo ? semanticas.aReceber : theme.colorScheme.onSurface);

    final devedor = euPago ? 'Você' : divida.devedor.nome;
    final credor = euRecebo ? 'você' : divida.credor.nome;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Column(
          children: [
            Row(
              children: [
                Icon(Icons.arrow_forward_rounded, size: 20, color: cor),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '$devedor paga $credor',
                    style: theme.textTheme.bodyLarge,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  Formatters.dinheiro(divida.valor),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: cor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            if (aoAcertar != null)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: aoAcertar,
                  icon: const Icon(Icons.done_all, size: 18),
                  label: const Text('Registrar acerto'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
