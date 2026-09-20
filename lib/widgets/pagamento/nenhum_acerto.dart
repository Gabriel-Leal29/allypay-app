import "package:flutter/material.dart";

import "package:allypay_app/widgets/empty_state.dart";

/// Grupo sem nenhuma quitação registrada. Rolável para o pull-to-refresh valer.
class NenhumAcerto extends StatelessWidget {
  const NenhumAcerto({super.key, required this.aoRegistrar});

  final VoidCallback aoRegistrar;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            icon: Icons.handshake_outlined,
            titulo: "Nenhum acerto por aqui",
            mensagem:
                "Quando você pagar alguém do grupo, registre aqui para o "
                "AllyPay descontar esse valor dos saldos.",
            acao: FilledButton.icon(
              onPressed: aoRegistrar,
              icon: const Icon(Icons.add),
              label: const Text("Registrar acerto"),
            ),
          ),
        ),
      ],
    );
  }
}
