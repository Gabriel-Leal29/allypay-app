import 'package:flutter/material.dart';

import 'package:allypay_app/core/utils/formatters.dart';
import 'package:allypay_app/model/despesa/despesa.dart';

enum AcaoDespesa { editar, excluir }

/// O que dá para fazer com uma despesa. Abre para qualquer uma do grupo: nas
/// que não são suas, explica por que não há botões em vez de simplesmente não
/// reagir ao toque.
class AcoesDespesaSheet extends StatelessWidget {
  const AcoesDespesaSheet({
    super.key,
    required this.despesa,
    required this.podeEditar,
  });

  final Despesa despesa;

  /// Só quem pagou edita ou exclui — o back devolve 403 para os demais.
  final bool podeEditar;

  static Future<AcaoDespesa?> mostrar(
    BuildContext context, {
    required Despesa despesa,
    required bool podeEditar,
  }) {
    return showModalBottomSheet<AcaoDespesa>(
      context: context,
      builder: (context) =>
          AcoesDespesaSheet(despesa: despesa, podeEditar: podeEditar),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: theme.colorScheme.primary.withValues(
                    alpha: 0.15,
                  ),
                  child: Text(
                    despesa.categoriaExibida.emoji,
                    style: const TextStyle(fontSize: 20),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        despesa.descricao,
                        style: theme.textTheme.titleMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${despesa.pagoPor.nome} · '
                        '${Formatters.dataCompleta(despesa.data)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  Formatters.dinheiro(despesa.valor),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),

          if (podeEditar) ...[
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Editar despesa'),
              onTap: () => Navigator.pop(context, AcaoDespesa.editar),
            ),
            ListTile(
              leading: Icon(
                Icons.delete_outline,
                color: theme.colorScheme.error,
              ),
              title: Text(
                'Excluir despesa',
                style: TextStyle(color: theme.colorScheme.error),
              ),
              onTap: () => Navigator.pop(context, AcaoDespesa.excluir),
            ),
          ] else
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
              child: Row(
                children: [
                  Icon(
                    Icons.lock_outline,
                    size: 20,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Só quem pagou pode editar ou excluir esta despesa.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
