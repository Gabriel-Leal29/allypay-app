import "package:flutter/material.dart";
import "package:provider/provider.dart";

import "package:allypay_app/core/network/api_exception.dart";
import "package:allypay_app/model/pagamento/pagamento.dart";
import "package:allypay_app/providers/pagamentos_provider.dart";
import "package:allypay_app/widgets/erro_carregamento.dart";
import "package:allypay_app/widgets/pagamento/lista_acertos.dart";
import "package:allypay_app/widgets/pagamento/nenhum_acerto.dart";

/// Aba "Acertos" do detalhe do grupo: os quatro estados da lista.
class AbaAcertos extends StatelessWidget {
  const AbaAcertos({
    super.key,
    required this.usuarioId,
    required this.aoRegistrar,
    this.aoTocarPagamento,
    this.aoReenviarPagamento,
    this.aoConfirmarPagamento,
    this.aoRejeitarPagamento,
    this.decidindoIdLocal,
  });

  final int? usuarioId;
  final VoidCallback aoRegistrar;
  final ValueChanged<Pagamento>? aoTocarPagamento;
  final ValueChanged<Pagamento>? aoReenviarPagamento;
  final ValueChanged<Pagamento>? aoConfirmarPagamento;
  final ValueChanged<Pagamento>? aoRejeitarPagamento;
  final int? decidindoIdLocal;

  @override
  Widget build(BuildContext context) {
    final pagamentos = context.watch<PagamentosProvider>();

    return switch (pagamentos.status) {
      PagamentosStatus.carregando => const Center(child: CircularProgressIndicator()),
      PagamentosStatus.erro => ErroCarregamento(
        erro: pagamentos.erro!,
        tituloPadrao: "Não foi possível carregar os acertos",
        aoTentarNovamente: () => context.read<PagamentosProvider>().carregar(),
      ),
      PagamentosStatus.pronto => RefreshIndicator(
        onRefresh: () => _atualizar(context),
        child: pagamentos.vazio
            ? NenhumAcerto(aoRegistrar: aoRegistrar)
            : ListaAcertos(
                pagamentos: pagamentos.pagamentos,
                usuarioId: usuarioId,
                temMais: pagamentos.temMais,
                carregandoMais: pagamentos.carregandoMais,
                aoCarregarMais: () => _carregarMais(context),
                aoTocar: aoTocarPagamento,
                aoReenviar: aoReenviarPagamento,
                aoConfirmar: aoConfirmarPagamento,
                aoRejeitar: aoRejeitarPagamento,
                decidindoIdLocal: decidindoIdLocal,
              ),
      ),
    };
  }

  Future<void> _atualizar(BuildContext context) async {
    try {
      await context.read<PagamentosProvider>().atualizar();
    } on ApiException catch (e) {
      if (!context.mounted) {
        return;
      }
      _avisar(context, e.message);
    } on Exception catch (e) {
      debugPrint("Erro inesperado ao atualizar os acertos: $e");
      if (!context.mounted) {
        return;
      }
      _avisar(context, ApiException.mensagemPadrao(TipoFalha.desconhecido));
    }
  }

  Future<void> _carregarMais(BuildContext context) async {
    try {
      await context.read<PagamentosProvider>().carregarMais();
    } on ApiException catch (e) {
      if (!context.mounted) {
        return;
      }
      _avisar(context, e.message);
    } on Exception catch (e) {
      debugPrint("Erro inesperado ao carregar mais acertos: $e");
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
