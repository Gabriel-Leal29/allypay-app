import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:allypay_app/providers/confirmacoes_provider.dart';
import 'package:allypay_app/widgets/faixa_conexao.dart';

/// Casca com as bottom tabs (Início · Grupos · Perfil) usada pelo
/// `StatefulShellRoute` do go_router. Cada aba mantém sua própria pilha de
/// navegação.
class ScaffoldWithNavBar extends StatelessWidget {
  const ScaffoldWithNavBar({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    // Acertos esperando decisão vivem dentro de um grupo, então o aviso mora na
    // aba Grupos — é o caminho até eles.
    final aguardando = context.watch<ConfirmacoesProvider>().aguardando;

    return Scaffold(
      // A faixa fica acima de tudo: o aviso de offline vale para as três abas.
      body: Column(
        children: [
          const FaixaConexao(),
          Expanded(child: navigationShell),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) => navigationShell.goBranch(
          index,
          // Tocar na aba já ativa volta para a raiz da pilha dela.
          initialLocation: index == navigationShell.currentIndex,
        ),
        destinations: [
          const NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Início'),
          NavigationDestination(
            icon: Badge.count(
              count: aguardando,
              isLabelVisible: aguardando > 0,
              child: const Icon(Icons.groups_outlined),
            ),
            selectedIcon: Badge.count(
              count: aguardando,
              isLabelVisible: aguardando > 0,
              child: const Icon(Icons.groups),
            ),
            label: 'Grupos',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}
