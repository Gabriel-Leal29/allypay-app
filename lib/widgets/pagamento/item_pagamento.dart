import 'package:flutter/material.dart';

import 'package:allypay_app/app/theme/app_colors.dart';
import 'package:allypay_app/core/utils/formatters.dart';
import 'package:allypay_app/model/pagamento/pagamento.dart';
import 'package:allypay_app/widgets/selo_pendente.dart';

/// Linha da lista de acertos: "Você pagou Bruna · R$ 30,00 · 02/08".
class ItemPagamento extends StatelessWidget {
  const ItemPagamento({
    super.key,
    required this.pagamento,
    required this.usuarioId,
    this.onTap,
    this.aoReenviar,
  });

  final Pagamento pagamento;
  final int? usuarioId;
  final VoidCallback? onTap;

  /// Tentar subir de novo este acerto. Só aparece quando ele está pendente.
  final VoidCallback? aoReenviar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semanticas = theme.extension<SemanticColors>()!;

    final euPaguei = pagamento.pagador.id == usuarioId;
    final euRecebi = pagamento.recebedor.id == usuarioId;

    // Mesma semântica do resto do app: saiu do seu bolso é vermelho, entrou é
    // verde, entre outras pessoas é neutro.
    final cor = euPaguei
        ? semanticas.aPagar
        : (euRecebi ? semanticas.aReceber : theme.colorScheme.onSurface);

    final pagador = euPaguei ? 'Você' : pagamento.pagador.nome;
    final recebedor = euRecebi ? 'você' : pagamento.recebedor.nome;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: theme.colorScheme.primary.withValues(
                  alpha: 0.15,
                ),
                child: Icon(
                  Icons.handshake_outlined,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$pagador pagou $recebedor',
                      style: theme.textTheme.titleSmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (pagamento.pendente) ...[
                      const SizedBox(height: 4),
                      SeloPendente(aoReenviar: aoReenviar),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    Formatters.dinheiro(pagamento.valor),
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: cor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    Formatters.diaMes(pagamento.data),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
