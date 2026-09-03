import 'package:flutter/material.dart';

import 'package:allypay_app/core/utils/formatters.dart';
import 'package:allypay_app/model/despesa/despesa.dart';
import 'package:allypay_app/widgets/selo_pendente.dart';

class ItemDespesa extends StatelessWidget {
  const ItemDespesa({
    super.key,
    required this.despesa,
    required this.usuarioId,
    this.mostrarGrupo = true,
    this.onTap,
    this.aoReenviar,
  });

  final Despesa despesa;

  /// Usuário logado — quando ele é quem pagou, o subtítulo mostra "Você".
  final int? usuarioId;

  /// Dentro de um grupo o nome dele é repetição; no dashboard é essencial.
  final bool mostrarGrupo;

  final VoidCallback? onTap;

  /// Tentar subir de novo esta despesa. Só aparece quando ela está pendente.
  final VoidCallback? aoReenviar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final quemPagou = despesa.pagoPor.id == usuarioId
        ? 'Você'
        : despesa.pagoPor.nome;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  despesa.categoriaExibida.emoji,
                  style: const TextStyle(fontSize: 18),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      despesa.descricao,
                      style: theme.textTheme.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      mostrarGrupo
                          ? '${despesa.grupoNome} · $quemPagou'
                          : quemPagou,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (despesa.pendente) ...[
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
                    Formatters.dinheiro(despesa.valor),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    Formatters.diaMes(despesa.data),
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
