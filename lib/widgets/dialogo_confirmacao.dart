import 'package:flutter/material.dart';

/// Pergunta antes de uma ação que não dá para desfazer.
/// Devolve `false` também quando o usuário fecha o diálogo por fora.
Future<bool> confirmarAcao(
  BuildContext context, {
  required String titulo,
  required String mensagem,
  required String textoConfirmar,
  bool perigoso = false,
}) async {
  final scheme = Theme.of(context).colorScheme;

  final resposta = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(titulo),
      content: Text(mensagem),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          style: perigoso
              ? FilledButton.styleFrom(
                  backgroundColor: scheme.error,
                  foregroundColor: scheme.onError,
                )
              : null,
          child: Text(textoConfirmar),
        ),
      ],
    ),
  );

  return resposta ?? false;
}
