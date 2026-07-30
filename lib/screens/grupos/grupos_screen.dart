import 'package:flutter/material.dart';

import 'package:allypay_app/widgets/empty_state.dart';

class GruposScreen extends StatelessWidget {
  const GruposScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Grupos')),
      body: const EmptyState(
        icon: Icons.groups_outlined,
        titulo: 'Seus grupos aparecerão aqui',
        mensagem:
            'Crie um grupo para dividir despesas de viagens, '
            'repúblicas, churrascos e o que mais precisar.',
      ),
    );
  }
}
