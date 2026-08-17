import 'package:flutter/material.dart';

import 'package:allypay_app/model/auth/usuario_resumo.dart';
import 'package:allypay_app/model/grupo/grupo.dart';
import 'package:allypay_app/widgets/grupo/item_participante.dart';

/// Aba "Participantes" do detalhe do grupo: identidade do grupo e quem está
/// dentro dele.
class AbaParticipantes extends StatelessWidget {
  const AbaParticipantes({
    super.key,
    required this.grupo,
    required this.usuarioId,
    required this.aoAdicionar,
    required this.aoRemover,
  });

  final Grupo grupo;
  final int? usuarioId;
  final VoidCallback aoAdicionar;
  final ValueChanged<UsuarioResumo> aoRemover;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final podeGerenciar = grupo.podeGerenciar(usuarioId);
    final podeConvidar = grupo.podeConvidar(usuarioId);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _CabecalhoGrupo(grupo: grupo, usuarioId: usuarioId),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: Text('Participantes', style: theme.textTheme.titleMedium),
            ),
            if (podeConvidar)
              TextButton.icon(
                onPressed: aoAdicionar,
                icon: const Icon(Icons.person_add_alt),
                label: const Text('Adicionar'),
              ),
          ],
        ),
        const SizedBox(height: 8),
        for (final participante in grupo.participantes) ...[
          ItemParticipante(
            participante: participante,
            ehVoce: participante.id == usuarioId,
            ehDono: grupo.dono?.id == participante.id,
            // O dono não pode ser removido; e só quem gerencia remove os outros.
            aoRemover: podeGerenciar && grupo.dono?.id != participante.id
                ? () => aoRemover(participante)
                : null,
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _CabecalhoGrupo extends StatelessWidget {
  const _CabecalhoGrupo({required this.grupo, required this.usuarioId});

  final Grupo grupo;
  final int? usuarioId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dono = grupo.dono;
    final total = grupo.participantes.length;

    final criadoPor = dono == null
        ? 'Grupo sem dono definido'
        : 'Criado por ${grupo.ehDono(usuarioId) ? 'você' : dono.nome}';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: theme.colorScheme.primary.withValues(
                alpha: 0.15,
              ),
              child: Icon(
                Icons.groups_rounded,
                size: 28,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(grupo.nomeGrupo, style: theme.textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Text(
                    '$criadoPor · ${total == 1 ? '1 participante' : '$total participantes'}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
