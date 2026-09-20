import "package:flutter/material.dart";

import "package:allypay_app/model/auth/usuario_resumo.dart";
import "package:allypay_app/widgets/avatar_iniciais.dart";

class ItemParticipante extends StatelessWidget {
  const ItemParticipante({
    super.key,
    required this.participante,
    required this.ehVoce,
    required this.ehDono,
    this.aoRemover,
  });

  final UsuarioResumo participante;
  final bool ehVoce;
  final bool ehDono;

  /// Null quando o usuário logado não pode remover esta pessoa.
  final VoidCallback? aoRemover;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            AvatarIniciais(usuario: participante, raio: 18),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    ehVoce ? "${participante.nome} (você)" : participante.nome,
                    style: theme.textTheme.bodyLarge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  // Explica sozinho por que essa pessoa não entra nas despesas
                  // novas, mas continua aqui e no histórico.
                  if (!participante.ativo)
                    Text(
                      "Conta excluída",
                      style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                ],
              ),
            ),
            if (ehDono)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  "Dono",
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            if (aoRemover != null)
              IconButton(
                onPressed: aoRemover,
                icon: const Icon(Icons.person_remove_outlined),
                tooltip: "Remover do grupo",
                color: theme.colorScheme.error,
              ),
          ],
        ),
      ),
    );
  }
}
