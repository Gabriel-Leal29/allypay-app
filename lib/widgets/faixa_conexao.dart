import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:allypay_app/providers/conexao_provider.dart';

/// Faixa fina no topo do app: diz que está offline e quantos lançamentos ainda
/// esperam para subir. Some sozinha quando não há nada a avisar.
class FaixaConexao extends StatelessWidget {
  const FaixaConexao({super.key});

  @override
  Widget build(BuildContext context) {
    final conexao = context.watch<ConexaoProvider>();
    final offline = conexao.offline;
    final pendentes = conexao.pendentes;

    if (!offline && pendentes == 0) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    // Offline é aviso (âmbar da marca); só pendências, com rede, é informação.
    final fundo = offline
        ? scheme.primary.withValues(alpha: 0.16)
        : scheme.surfaceContainerHighest;
    final cor = offline ? scheme.primary : scheme.onSurfaceVariant;

    return Material(
      color: fundo,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Icon(
                offline ? Icons.cloud_off_rounded : Icons.cloud_upload_outlined,
                size: 16,
                color: cor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _mensagem(offline, pendentes),
                  style: theme.textTheme.labelMedium?.copyWith(color: cor),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _mensagem(bool offline, int pendentes) {
    final itens = pendentes == 1
        ? '1 lançamento aguardando envio'
        : '$pendentes lançamentos aguardando envio';

    if (!offline) return itens;
    if (pendentes == 0) return 'Sem conexão — mostrando dados salvos.';
    return 'Sem conexão — $itens.';
  }
}
