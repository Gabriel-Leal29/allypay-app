import "package:flutter/material.dart";

import "package:allypay_app/widgets/empty_state.dart";

/// Grupo sem nenhuma despesa lançada. Rolável para o pull-to-refresh valer.
class NenhumaDespesa extends StatelessWidget {
  const NenhumaDespesa({super.key, required this.aoLancar});

  final VoidCallback aoLancar;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            icon: Icons.receipt_long_outlined,
            titulo: "Nenhuma despesa por aqui",
            mensagem:
                "Lance a primeira despesa do grupo e o AllyPay divide a conta "
                "entre os participantes.",
            acao: FilledButton.icon(
              onPressed: aoLancar,
              icon: const Icon(Icons.add),
              label: const Text("Lançar despesa"),
            ),
          ),
        ),
      ],
    );
  }
}
