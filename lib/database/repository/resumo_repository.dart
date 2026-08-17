import 'package:allypay_app/database/repository/despesa_repository.dart';
import 'package:allypay_app/database/repository/grupo_repository.dart';
import 'package:allypay_app/database/repository/pagamento_repository.dart';
import 'package:allypay_app/model/grupo/calculadora_resumo.dart';
import 'package:allypay_app/model/grupo/divida.dart';
import 'package:allypay_app/model/grupo/resumo_grupo.dart';

typedef Fechamento = ({ResumoGrupo resumo, List<Divida> dividas});

/// O resumo não é buscado na API: é calculado sobre o que está no banco local.
/// Assim ele continua de pé offline e já conta a despesa que ainda não subiu.
class ResumoRepository {
  const ResumoRepository(this._grupos, this._despesas, this._pagamentos);

  final GrupoRepository _grupos;
  final DespesaRepository _despesas;
  final PagamentoRepository _pagamentos;

  Future<Fechamento?> lerCache(int grupoRemoto) async {
    final grupo = await _grupos.lerCacheDeUm(grupoRemoto);
    if (grupo == null) return null;

    final resumo = CalculadoraResumo.resumo(
      grupo: grupo,
      despesas: await _despesas.lerCache(grupoRemoto),
      pagamentos: await _pagamentos.lerCache(grupoRemoto),
    );
    return (resumo: resumo, dividas: CalculadoraResumo.dividas(resumo));
  }

  /// Puxa **todas** as páginas antes de calcular: conta feita sobre meia lista
  /// de despesas daria um saldo errado.
  Future<Fechamento> sincronizar(int grupoRemoto) async {
    await _grupos.buscar(grupoRemoto);
    await _despesas.sincronizarTudo(grupoRemoto);
    await _pagamentos.sincronizarTudo(grupoRemoto);

    final fechamento = await lerCache(grupoRemoto);
    if (fechamento == null) {
      throw StateError('Grupo $grupoRemoto sumiu do cache durante a sincronização.');
    }
    return fechamento;
  }
}
