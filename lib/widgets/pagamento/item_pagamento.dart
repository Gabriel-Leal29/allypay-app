import 'package:flutter/material.dart';

import 'package:allypay_app/app/theme/app_colors.dart';
import 'package:allypay_app/core/utils/formatters.dart';
import 'package:allypay_app/model/pagamento/pagamento.dart';
import 'package:allypay_app/model/pagamento/status_pagamento.dart';
import 'package:allypay_app/widgets/selo_pendente.dart';

/// Linha da lista de acertos: "Você pagou Bruna · R$ 30,00 · 02/08".
class ItemPagamento extends StatelessWidget {
  const ItemPagamento({
    super.key,
    required this.pagamento,
    required this.usuarioId,
    this.onTap,
    this.aoReenviar,
    this.aoConfirmar,
    this.aoRejeitar,
    this.decidindo = false,
  });

  final Pagamento pagamento;
  final int? usuarioId;
  final VoidCallback? onTap;

  /// Tentar subir de novo este acerto. Só aparece quando ele está pendente.
  final VoidCallback? aoReenviar;

  /// Decisão do recebedor — só aparecem quando é a vez dele.
  final VoidCallback? aoConfirmar;
  final VoidCallback? aoRejeitar;
  final bool decidindo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semanticas = theme.extension<SemanticColors>()!;

    final euPaguei = pagamento.pagador.id == usuarioId;
    final euRecebi = pagamento.recebedor.id == usuarioId;

    // Mesma semântica do resto do app: saiu do seu bolso é vermelho, entrou é
    // verde, entre outras pessoas é neutro.
    final cor = euPaguei ? semanticas.aPagar : (euRecebi ? semanticas.aReceber : theme.colorScheme.onSurface);

    final pagador = euPaguei ? 'Você' : pagamento.pagador.nome;
    final recebedor = euRecebi ? 'você' : pagamento.recebedor.nome;

    final minhaVez = pagamento.podeDecidirRecebimento(usuarioId) && aoConfirmar != null;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.15),
                    child: Icon(Icons.handshake_outlined, size: 20, color: theme.colorScheme.primary),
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
                        // Acerto que nem subiu ainda não tem status no servidor:
                        // mostrar "aguardando confirmação" ali seria ruído.
                        if (pagamento.id != null) ...[const SizedBox(height: 4), _SeloStatus(status: pagamento.status)],
                        if (pagamento.pendente) ...[const SizedBox(height: 4), SeloPendente(aoReenviar: aoReenviar)],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        Formatters.dinheiro(pagamento.valor),
                        style: theme.textTheme.titleSmall?.copyWith(color: cor, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        Formatters.diaMes(pagamento.data),
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ],
              ),
              if (minhaVez) ...[
                const Divider(height: 20),
                _AcoesDoRecebedor(aoConfirmar: aoConfirmar, aoRejeitar: aoRejeitar, decidindo: decidindo),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SeloStatus extends StatelessWidget {
  const _SeloStatus({required this.status});

  final StatusPagamento status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final (icone, cor) = switch (status) {
      StatusPagamento.aguardandoConfirmacao => (Icons.hourglass_empty_rounded, theme.colorScheme.primary),
      StatusPagamento.confirmado => (Icons.check_circle_outline, theme.colorScheme.onSurfaceVariant),
      StatusPagamento.rejeitado => (Icons.cancel_outlined, theme.colorScheme.onSurfaceVariant),
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icone, size: 14, color: cor),
        const SizedBox(width: 4),
        Text(status.rotulo, style: theme.textTheme.labelSmall?.copyWith(color: cor)),
      ],
    );
  }
}

class _AcoesDoRecebedor extends StatelessWidget {
  const _AcoesDoRecebedor({required this.aoConfirmar, required this.aoRejeitar, required this.decidindo});

  final VoidCallback? aoConfirmar;
  final VoidCallback? aoRejeitar;
  final bool decidindo;

  @override
  Widget build(BuildContext context) {
    if (decidindo) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 6),
        child: Center(child: SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))),
      );
    }

    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: aoRejeitar,
            icon: const Icon(Icons.close_rounded, size: 18),
            label: const Text('Não recebi'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: FilledButton.icon(
            onPressed: aoConfirmar,
            icon: const Icon(Icons.check_rounded, size: 18),
            label: const Text('Recebi'),
          ),
        ),
      ],
    );
  }
}
