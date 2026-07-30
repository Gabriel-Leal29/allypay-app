import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:allypay_app/app/router.dart';
import 'package:allypay_app/widgets/empty_state.dart';

/// Usuário sem nenhum grupo. O `SliverFillRemaining` centraliza o conteúdo e
/// ainda deixa o pull-to-refresh funcionar.
class SemGrupos extends StatelessWidget {
  const SemGrupos({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            icon: Icons.groups_outlined,
            titulo: 'Comece criando um grupo',
            mensagem:
                'Junte quem divide as contas com você e lance a primeira despesa.',
            acao: FilledButton.icon(
              onPressed: () => context.goNamed(AppRoutes.grupos),
              icon: const Icon(Icons.add),
              label: const Text('Ver meus grupos'),
            ),
          ),
        ),
      ],
    );
  }
}
