import 'package:flutter/material.dart';

import 'package:allypay_app/widgets/empty_state.dart';

/// Lista de grupos vazia. Rolável para o pull-to-refresh continuar valendo.
class NenhumGrupo extends StatelessWidget {
  const NenhumGrupo({super.key, required this.aoCriar});

  final VoidCallback aoCriar;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            icon: Icons.groups_outlined,
            titulo: 'Seus grupos aparecerão aqui',
            mensagem:
                'Crie um grupo para dividir despesas de viagens, '
                'repúblicas, churrascos e o que mais precisar.',
            acao: FilledButton.icon(
              onPressed: aoCriar,
              icon: const Icon(Icons.add),
              label: const Text('Criar grupo'),
            ),
          ),
        ),
      ],
    );
  }
}
