import "package:allypay_app/model/grupo/calculadora_resumo.dart";
import "package:allypay_app/model/grupo/divida.dart";
import "package:allypay_app/model/grupo/resumo_grupo.dart";
import "package:allypay_app/service/despesa_service.dart";
import "package:allypay_app/service/grupo_service.dart";
import "package:allypay_app/service/pagamento_service.dart";

typedef Fechamento = ({ResumoGrupo resumo, List<Divida> dividas});

/// O resumo não é buscado na API: é calculado sobre o que está no banco local.
/// Assim ele continua de pé offline e já conta a despesa que ainda não subiu.
class ResumoService {
  const ResumoService(this._gruposService, this._despesasService, this._pagamentosService);

  final GrupoService _gruposService;
  final DespesaService _despesasService;
  final PagamentoService _pagamentosService;

  Future<Fechamento?> lerCache(int grupoLocal) async {
    final grupo = await _gruposService.lerCachePorId(grupoLocal);
    if (grupo == null) {
      return null;
    }

    final resumo = CalculadoraResumo.resumo(
      grupo: grupo,
      despesas: await _despesasService.lerCache(grupoLocal),
      pagamentos: await _pagamentosService.lerCache(grupoLocal),
    );
    return (resumo: resumo, dividas: CalculadoraResumo.dividas(resumo));
  }

  Future<Map<int, double>> lerSaldosPorGrupo(int usuarioId) async {
    final saldos = <int, double>{};

    for (final grupo in await _gruposService.lerCache(usuarioId)) {
      final idLocal = grupo.idLocal;
      if (idLocal == null) {
        continue;
      }

      saldos[idLocal] = CalculadoraResumo.saldoDe(
        usuarioId: usuarioId,
        grupo: grupo,
        despesas: await _despesasService.lerCache(idLocal),
        pagamentos: await _pagamentosService.lerCache(idLocal),
      );
    }
    return saldos;
  }

  /// Puxa **todas** as páginas antes de calcular: conta feita sobre meia lista
  /// de despesas daria um saldo errado
  Future<Fechamento> sincronizar(int idGrupoLocal) async {
    await _gruposService.sincronizarUm(idGrupoLocal);
    await _despesasService.sincronizarTudo(idGrupoLocal);
    await _pagamentosService.sincronizarTudo(idGrupoLocal);

    final fechamento = await lerCache(idGrupoLocal);
    if (fechamento == null) {
      throw StateError("Grupo $idGrupoLocal sumiu do cache na sincronização.");
    }
    return fechamento;
  }
}
