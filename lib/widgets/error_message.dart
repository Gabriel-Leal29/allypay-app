import "package:flutter/material.dart";

/// Caixa de erro padrão dos formulários — usada para a mensagem que veio da API.
class ErrorMessage extends StatelessWidget {
  const ErrorMessage(this.mensagem, {super.key});

  final String mensagem;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: scheme.errorContainer, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Icon(Icons.error_outline, size: 20, color: scheme.onErrorContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              mensagem,
              style: TextStyle(color: scheme.onErrorContainer),
              textAlign: TextAlign.justify,
            ),
          ),
        ],
      ),
    );
  }
}
