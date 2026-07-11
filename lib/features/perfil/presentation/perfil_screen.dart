import 'package:flutter/material.dart';

import '../../../widgets/empty_state.dart';

/// Perfil do usuário logado.
///
/// Placeholder da etapa 1; dados reais (`GET /me`) e "Sair" chegam com a auth
/// na etapa 2.
class PerfilScreen extends StatelessWidget {
  const PerfilScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: const EmptyState(
        icon: Icons.person_outline,
        titulo: 'Seu perfil aparecerá aqui',
        mensagem: 'Nome, e-mail e opções da conta ficam nesta aba.',
      ),
    );
  }
}
