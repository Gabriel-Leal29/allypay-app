import "package:flutter/material.dart";

import "package:allypay_app/core/network/api_exception.dart";
import "package:allypay_app/widgets/empty_state.dart";

/// Tela de carga que falhou, com a opção de tentar de novo.
///
/// O `tipo` da falha decide o texto: "sem conexão" pede outra atitude do
/// usuário do que "algo deu errado".
class ErroCarregamento extends StatelessWidget {
  const ErroCarregamento({
    super.key,
    required this.erro,
    required this.aoTentarNovamente,
    this.tituloPadrao = "Não foi possível carregar",
  });

  final ApiException erro;
  final VoidCallback aoTentarNovamente;
  final String tituloPadrao;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: erro.falhaDeRede ? Icons.wifi_off_rounded : Icons.error_outline,
      titulo: erro.falhaDeRede ? "Sem conexão com o servidor" : tituloPadrao,
      mensagem: erro.message,
      acao: FilledButton.icon(
        onPressed: aoTentarNovamente,
        icon: const Icon(Icons.refresh),
        label: const Text("Tentar de novo"),
      ),
    );
  }
}
