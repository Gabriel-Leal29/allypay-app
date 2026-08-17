import 'package:flutter/material.dart';

import 'package:allypay_app/model/despesa/despesa.dart';
import 'package:allypay_app/widgets/despesa/item_despesa.dart';

/// Lista paginada de despesas de um grupo.
class ListaDespesas extends StatelessWidget {
  const ListaDespesas({
    super.key,
    required this.despesas,
    required this.usuarioId,
    required this.temMais,
    required this.carregandoMais,
    required this.aoCarregarMais,
    this.aoTocar,
    this.aoReenviar,
  });

  final List<Despesa> despesas;
  final int? usuarioId;
  final bool temMais;
  final bool carregandoMais;
  final VoidCallback aoCarregarMais;
  final ValueChanged<Despesa>? aoTocar;
  final ValueChanged<Despesa>? aoReenviar;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      itemCount: despesas.length + (temMais ? 1 : 0),
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        if (index == despesas.length) {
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

        final despesa = despesas[index];
        return ItemDespesa(
          despesa: despesa,
          usuarioId: usuarioId,
          // Dentro do grupo, repetir o nome dele em toda linha é ruído.
          mostrarGrupo: false,
          onTap: aoTocar == null ? null : () => aoTocar!(despesa),
          aoReenviar: aoReenviar == null ? null : () => aoReenviar!(despesa),
        );
      },
    );
  }
}
