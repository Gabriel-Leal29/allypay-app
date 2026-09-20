import "package:flutter/material.dart";
import "package:provider/provider.dart";

import "package:allypay_app/core/network/api_exception.dart";
import "package:allypay_app/model/despesa/despesa.dart";
import "package:allypay_app/providers/despesas_provider.dart";
import "package:allypay_app/widgets/despesa/lista_despesas.dart";
import "package:allypay_app/widgets/despesa/nenhuma_despesa.dart";
import "package:allypay_app/widgets/erro_carregamento.dart";

/// Aba "Despesas" do detalhe do grupo: os quatro estados da lista.
class AbaDespesas extends StatelessWidget {
  const AbaDespesas({
    super.key,
    required this.usuarioId,
    required this.aoLancar,
    this.aoTocarDespesa,
    this.aoReenviarDespesa,
  });

  final int? usuarioId;
  final VoidCallback aoLancar;
  final ValueChanged<Despesa>? aoTocarDespesa;

  /// Reenvio manual de uma despesa que ficou pendente.
  final ValueChanged<Despesa>? aoReenviarDespesa;

  @override
  Widget build(BuildContext context) {
    final despesas = context.watch<DespesasProvider>();

    return switch (despesas.status) {
      DespesasStatus.carregando => const Center(child: CircularProgressIndicator()),
      DespesasStatus.erro => ErroCarregamento(
        erro: despesas.erro!,
        tituloPadrao: "Não foi possível carregar as despesas",
        aoTentarNovamente: () => context.read<DespesasProvider>().carregar(),
      ),
      DespesasStatus.pronto => RefreshIndicator(
        onRefresh: () => _atualizar(context),
        child: despesas.vazio
            ? NenhumaDespesa(aoLancar: aoLancar)
            : ListaDespesas(
                despesas: despesas.despesas,
                usuarioId: usuarioId,
                temMais: despesas.temMais,
                carregandoMais: despesas.carregandoMais,
                aoCarregarMais: () => _carregarMais(context),
                aoTocar: aoTocarDespesa,
                aoReenviar: aoReenviarDespesa,
              ),
      ),
    };
  }

  Future<void> _atualizar(BuildContext context) async {
    try {
      await context.read<DespesasProvider>().atualizar();
    } on ApiException catch (e) {
      if (!context.mounted) {
        return;
      }
      _avisar(context, e.message);
    } on Exception catch (e) {
      debugPrint("Erro inesperado ao atualizar as despesas: $e");
      if (!context.mounted) {
        return;
      }
      _avisar(context, ApiException.mensagemPadrao(TipoFalha.desconhecido));
    }
  }

  Future<void> _carregarMais(BuildContext context) async {
    try {
      await context.read<DespesasProvider>().carregarMais();
    } on ApiException catch (e) {
      if (!context.mounted) {
        return;
      }
      _avisar(context, e.message);
    } on Exception catch (e) {
      debugPrint("Erro inesperado ao carregar mais despesas: $e");
      if (!context.mounted) {
        return;
      }
      _avisar(context, ApiException.mensagemPadrao(TipoFalha.desconhecido));
    }
  }

  void _avisar(BuildContext context, String mensagem) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensagem)));
  }
}
