import 'package:flutter/material.dart';

import 'package:allypay_app/model/pagamento/pagamento.dart';
import 'package:allypay_app/widgets/pagamento/item_pagamento.dart';

/// Lista paginada de acertos do grupo.
class ListaAcertos extends StatelessWidget {
  const ListaAcertos({
    super.key,
    required this.pagamentos,
    required this.usuarioId,
    required this.temMais,
    required this.carregandoMais,
    required this.aoCarregarMais,
    this.aoTocar,
    this.aoReenviar,
    this.aoConfirmar,
    this.aoRejeitar,
    this.decidindoIdLocal,
  });

  final List<Pagamento> pagamentos;
  final int? usuarioId;
  final bool temMais;
  final bool carregandoMais;
  final VoidCallback aoCarregarMais;
  final ValueChanged<Pagamento>? aoTocar;
  final ValueChanged<Pagamento>? aoReenviar;
  final ValueChanged<Pagamento>? aoConfirmar;
  final ValueChanged<Pagamento>? aoRejeitar;

  /// Qual acerto está com a decisão em voo — só ele mostra o spinner.
  final int? decidindoIdLocal;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      itemCount: pagamentos.length + (temMais ? 1 : 0),
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        if (index == pagamentos.length) {
          return Padding(
            padding: const EdgeInsets.only(top: 8),
            child: carregandoMais
                ? const Center(child: CircularProgressIndicator())
                : OutlinedButton(onPressed: aoCarregarMais, child: const Text('Carregar mais')),
          );
        }

        final pagamento = pagamentos[index];
        return ItemPagamento(
          pagamento: pagamento,
          usuarioId: usuarioId,
          onTap: aoTocar == null ? null : () => aoTocar!(pagamento),
          aoReenviar: aoReenviar == null ? null : () => aoReenviar!(pagamento),
          aoConfirmar: aoConfirmar == null ? null : () => aoConfirmar!(pagamento),
          aoRejeitar: aoRejeitar == null ? null : () => aoRejeitar!(pagamento),
          decidindo: decidindoIdLocal != null && decidindoIdLocal == pagamento.idLocal,
        );
      },
    );
  }
}
