import "package:flutter/material.dart";

import "package:allypay_app/core/utils/formatters.dart";
import "package:allypay_app/model/convite/convite.dart";
import "package:allypay_app/widgets/avatar_iniciais.dart";

/// Um convite esperando resposta: quem chamou, para qual grupo e as duas saídas.
class ItemConvite extends StatelessWidget {
  const ItemConvite({
    super.key,
    required this.convite,
    required this.aoAceitar,
    required this.aoRecusar,
    this.respondendo = false,
  });

  final Convite convite;
  final VoidCallback aoAceitar;
  final VoidCallback aoRecusar;
  final bool respondendo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final criadoEm = convite.criadoEm;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AvatarIniciais(usuario: convite.convidadoPor, raio: 18),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        convite.grupoNome,
                        style: theme.textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        "${convite.convidadoPor.nome} convidou você",
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (criadoEm != null)
                  Text(
                    Formatters.diaMes(criadoEm),
                    style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              "Ao aceitar, você passa a ver as despesas do grupo e entra no rateio das próximas.",
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              textAlign: TextAlign.justify,
            ),
            const SizedBox(height: 12),
            if (respondendo)
              const Center(child: SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)))
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(onPressed: aoRecusar, child: const Text("Recusar")),
                  const SizedBox(width: 8),
                  FilledButton(onPressed: aoAceitar, child: const Text("Aceitar")),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
