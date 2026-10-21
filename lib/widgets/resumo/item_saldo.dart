import "package:flutter/material.dart";

import "package:allypay_app/app/theme/app_colors.dart";
import "package:allypay_app/core/utils/formatters.dart";
import "package:allypay_app/model/grupo/resumo_grupo.dart";
import "package:allypay_app/widgets/avatar_iniciais.dart";

/// Como está a conta de uma pessoa: quanto pagou e quanto sobra a receber ou
/// a pagar.
class ItemSaldo extends StatelessWidget {
  const ItemSaldo({
    super.key,
    required this.participante,
    required this.ehVoce,
    this.aoLembrar,
    this.jaLembrouHoje = false,
    this.enviandoLembrete = false,
  });

  final ParticipanteResumo participante;
  final bool ehVoce;

  /// Null quando não há o que lembrar: só quem paga você no "quem paga quem"
  /// ganha o sininho.
  final VoidCallback? aoLembrar;
  final bool jaLembrouHoje;
  final bool enviandoLembrete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semanticas = theme.extension<SemanticColors>()!;

    final (cor, rotulo) = switch (participante) {
      ParticipanteResumo(quitado: true) => (theme.colorScheme.onSurfaceVariant, "quitado"),
      ParticipanteResumo(aReceber: true) => (semanticas.aReceber, "a receber"),
      _ => (semanticas.aPagar, "deve"),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            AvatarIniciais(usuario: participante.usuario, raio: 18),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ehVoce ? "${participante.usuario.nome} (você)" : participante.usuario.nome,
                    style: theme.textTheme.bodyLarge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    "Pagou ${Formatters.dinheiro(participante.pagou)}",
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (aoLembrar != null)
              _BotaoLembrar(aoLembrar: aoLembrar!, jaLembrouHoje: jaLembrouHoje, enviando: enviandoLembrete),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  Formatters.dinheiro(participante.valorAbsoluto),
                  style: theme.textTheme.titleMedium?.copyWith(color: cor, fontWeight: FontWeight.w700),
                ),
                Text(rotulo, style: theme.textTheme.labelSmall?.copyWith(color: cor)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Manda um push amigável para quem deve. Apagado depois de usado no dia —
/// continua clicável para explicar por quê, em vez de virar botão morto.
class _BotaoLembrar extends StatelessWidget {
  const _BotaoLembrar({required this.aoLembrar, required this.jaLembrouHoje, required this.enviando});

  final VoidCallback aoLembrar;
  final bool jaLembrouHoje;
  final bool enviando;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (enviando) {
      return const SizedBox(
        width: 40,
        height: 40,
        child: Center(child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))),
      );
    }

    return IconButton(
      onPressed: aoLembrar,
      tooltip: jaLembrouHoje ? "Você já lembrou hoje" : "Lembrar desta dívida",
      visualDensity: VisualDensity.compact,
      icon: Icon(
        jaLembrouHoje ? Icons.notifications_off_outlined : Icons.notifications_active_outlined,
        size: 20,
        color: jaLembrouHoje ? theme.colorScheme.onSurfaceVariant : theme.colorScheme.primary,
      ),
    );
  }
}
