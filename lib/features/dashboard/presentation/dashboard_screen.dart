import 'package:flutter/material.dart';

import '../../../widgets/empty_state.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Início')),
      body: const EmptyState(
        icon: Icons.dashboard_outlined,
        titulo: 'Seu resumo aparecerá aqui',
        mensagem: 'Total gasto, a receber e a pagar de todos os seus grupos.',
      ),
    );
  }
}
