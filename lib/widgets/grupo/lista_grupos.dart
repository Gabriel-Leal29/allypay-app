import 'package:flutter/material.dart';

import 'package:allypay_app/model/grupo/grupo.dart';
import 'package:allypay_app/widgets/grupo/item_grupo.dart';

/// Lista paginada de grupos. O último item vira o botão "Carregar mais" quando
/// ainda há página seguinte.
class ListaGrupos extends StatelessWidget {
  const ListaGrupos({
    super.key,
    required this.grupos,
    required this.usuarioId,
    required this.temMais,
    required this.carregandoMais,
    required this.aoCarregarMais,
    required this.aoAbrir,
    this.aoReenviar,
  });

  final List<Grupo> grupos;
  final int? usuarioId;
  final bool temMais;
  final bool carregandoMais;
  final VoidCallback aoCarregarMais;
  final ValueChanged<Grupo> aoAbrir;
  final ValueChanged<Grupo>? aoReenviar;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      itemCount: grupos.length + (temMais ? 1 : 0),
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        if (index == grupos.length) {
          return Padding(
            padding: const EdgeInsets.only(top: 8),
            child: carregandoMais
                ? const Center(child: CircularProgressIndicator())
                : OutlinedButton(
                    onPressed: aoCarregarMais,
                    child: const Text('Carregar mais'),
                  ),
          );
        }
        final grupo = grupos[index];
        return ItemGrupo(
          grupo: grupo,
          usuarioId: usuarioId,
          onTap: () => aoAbrir(grupo),
          aoReenviar: aoReenviar == null ? null : () => aoReenviar!(grupo),
        );
      },
    );
  }
}
