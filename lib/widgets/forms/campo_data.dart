import 'package:flutter/material.dart';

import 'package:allypay_app/core/utils/formatters.dart';

// Campo de data dos formulários (despesa, acerto): abre o date picker no
// toque.
class CampoData extends StatelessWidget {
  const CampoData({super.key, required this.data, required this.aoTocar});

  // `null` = nenhuma data escolhida ainda.
  final DateTime? data;

  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final escolhida = data;
    return InkWell(
      onTap: aoTocar,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Data',
          prefixIcon: Icon(Icons.event_outlined),
        ),
        // Sem escolha, dizemos "Hoje" em vez de carimbar a data do aparelho —
        // quem define o dia nesse caso é o servidor.
        child: Text(
          escolhida == null ? 'Hoje' : Formatters.dataCompleta(escolhida),
        ),
      ),
    );
  }
}
