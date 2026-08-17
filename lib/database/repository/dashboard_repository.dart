import 'package:allypay_app/database/repository/despesa_repository.dart';
import 'package:allypay_app/database/repository/grupo_repository.dart';
import 'package:allypay_app/database/repository/pagamento_repository.dart';
import 'package:allypay_app/model/dashboard/calculadora_dashboard.dart';
import 'package:allypay_app/model/dashboard/dashboard_resumo.dart';

/// Como o resumo do grupo, o dashboard é calculado sobre o banco local — a
/// diferença é que ele soma **todos** os grupos.
class DashboardRepository {
  const DashboardRepository(this._grupos, this._despesas, this._pagamentos);

  final GrupoRepository _grupos;
  final DespesaRepository _despesas;
  final PagamentoRepository _pagamentos;

  Future<DashboardResumo> lerCache(int usuarioId) async {
    final grupos = await _grupos.lerCache();

    return CalculadoraDashboard.calcular(
      usuarioId: usuarioId,
      grupos: [
        for (final grupo in grupos)
          (
            grupo: grupo,
            despesas: await _despesas.lerCache(grupo.idLocal!),
            pagamentos: await _pagamentos.lerCache(grupo.idLocal!),
          ),
      ],
    );
  }

  /// A sincronização completa do app: sobe o que ficou pendente e baixa todos
  /// os grupos com todas as despesas e acertos.
  ///
  /// Roda quando o Início abre, ou seja, logo depois do login — é ela que faz
  /// o que o usuário lançou offline subir sozinho, sem precisar abrir o grupo.
  /// Puxar tudo é o que torna o número confiável: somar meia base seria pior
  /// do que não mostrar nada.
  Future<DashboardResumo> sincronizar(int usuarioId) async {
    // Os grupos vão primeiro: uma despesa lançada num grupo criado offline só
    // tem para onde ir depois que o grupo dela ganha id no servidor.
    await _grupos.enviarPendentes();
    await _grupos.sincronizarTudo();

    for (final grupo in await _grupos.lerCache()) {
      await _despesas.enviarPendentes(grupo.idLocal!);
      await _pagamentos.enviarPendentes(grupo.idLocal!);
      await _despesas.sincronizarTudo(grupo.idLocal!);
      await _pagamentos.sincronizarTudo(grupo.idLocal!);
    }

    return lerCache(usuarioId);
  }
}
