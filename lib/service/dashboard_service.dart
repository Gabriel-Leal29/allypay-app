import "package:allypay_app/model/dashboard/calculadora_dashboard.dart";
import "package:allypay_app/model/dashboard/dashboard_resumo.dart";
import "package:allypay_app/service/despesa_service.dart";
import "package:allypay_app/service/grupo_service.dart";
import "package:allypay_app/service/pagamento_service.dart";

/// Como o resumo do grupo, o dashboard é calculado sobre o banco local — a
/// diferença é que ele soma **todos** os grupos.
class DashboardService {
  const DashboardService(this._gruposService, this._despesasService, this._pagamentosService);

  final GrupoService _gruposService;
  final DespesaService _despesasService;
  final PagamentoService _pagamentosService;

  Future<DashboardResumo> lerCache(int usuarioId) async {
    final grupos = await _gruposService.lerCache(usuarioId);

    return CalculadoraDashboard.calcular(
      usuarioId: usuarioId,
      grupos: [
        for (final grupo in grupos)
          (
            grupo: grupo,
            despesas: await _despesasService.lerCache(grupo.idLocal!),
            pagamentos: await _pagamentosService.lerCache(grupo.idLocal!),
          ),
      ],
    );
  }

  /// A sincronização completa do app. Roda quando o Início abre, ou seja, logo
  /// depois do login — é ela que faz o que o usuário lançou offline subir
  /// sozinho, sem precisar abrir o grupo.
  Future<DashboardResumo> sincronizar(int usuarioId) async {
    // Os grupos vão primeiro: uma despesa lançada num grupo criado offline só
    // tem para onde ir depois que o grupo dela ganha id no servidor.
    await _gruposService.enviarPendentes(usuarioId);
    await _gruposService.sincronizarTudo(usuarioId);

    for (final grupo in await _gruposService.lerCache(usuarioId)) {
      await _despesasService.enviarPendentes(grupo.idLocal!);
      await _pagamentosService.enviarPendentes(grupo.idLocal!);
      await _despesasService.sincronizarTudo(grupo.idLocal!);
      await _pagamentosService.sincronizarTudo(grupo.idLocal!);
    }

    return lerCache(usuarioId);
  }
}
