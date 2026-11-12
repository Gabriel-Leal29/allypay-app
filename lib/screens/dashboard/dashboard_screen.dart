import "dart:async";

import "package:flutter/material.dart";
import "package:provider/provider.dart";
import "package:go_router/go_router.dart";

import "package:allypay_app/app/router.dart";

import "package:allypay_app/core/network/api_exception.dart";
import "package:allypay_app/providers/auth_provider.dart";
import "package:allypay_app/providers/convites_provider.dart";
import "package:allypay_app/providers/dashboard_provider.dart";
import "package:allypay_app/widgets/convite/sininho_convites.dart";
import "package:allypay_app/widgets/dashboard/resumo_dashboard.dart";
import "package:allypay_app/widgets/dashboard/sem_grupos.dart";
import "package:allypay_app/widgets/erro_carregamento.dart";

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  Future<void> _atualizar(BuildContext context) async {
    // O Início é onde o app abre: puxar aqui também acende o sininho.
    unawaited(context.read<ConvitesProvider>().carregar());

    try {
      await context.read<DashboardProvider>().atualizar();
    } on ApiException catch (e) {
      if (!context.mounted) {
        return;
      }
      _avisar(context, e.message);
    } on Exception catch (e) {
      debugPrint("Erro inesperado ao atualizar o dashboard: $e");
      if (!context.mounted) {
        return;
      }
      _avisar(context, ApiException.mensagemPadrao(TipoFalha.desconhecido));
    }
  }

  void _avisar(BuildContext context, String mensagem) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensagem)));
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<DashboardProvider>();
    final usuario = context.watch<AuthProvider>().usuario;
    final primeiroNome = (usuario?.nome ?? "").trim().split(" ").first;

    return Scaffold(
      appBar: AppBar(
        title: Text(primeiroNome.isEmpty ? "Início" : "Olá, $primeiroNome"),
        actions: const [SininhoConvites()],
      ),
      body: switch (dashboard.status) {
        DashboardStatus.carregando => const Center(child: CircularProgressIndicator()),
        DashboardStatus.erro => ErroCarregamento(
          erro: dashboard.erro!,
          aoTentarNovamente: () => context.read<DashboardProvider>().carregar(),
        ),
        DashboardStatus.pronto => RefreshIndicator(
          onRefresh: () => _atualizar(context),
          child: dashboard.resumo!.vazio
              ? const SemGrupos()
              : ResumoDashboard(
                  resumo: dashboard.resumo!,
                  usuarioId: usuario?.id,
                  aoVerGrupos: () => context.goNamed(AppRoutes.grupos),
                ),
        ),
      },
    );
  }
}
