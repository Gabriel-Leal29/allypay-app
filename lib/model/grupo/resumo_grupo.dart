import "package:allypay_app/model/auth/usuario_resumo.dart";

class ParticipanteResumo {
  const ParticipanteResumo({required this.usuario, required this.pagou, required this.saldo});

  final UsuarioResumo usuario;

  /// Total que essa pessoa colocou em despesas do grupo.
  final double pagou;

  /// Positivo = tem a receber; negativo = deve.
  final double saldo;

  /// Centavo de arredondamento do rateio não é dívida.
  bool get quitado => saldo.abs() < 0.01;

  bool get aReceber => !quitado && saldo > 0;

  /// O sinal vira cor e texto na tela, não número negativo.
  double get valorAbsoluto => saldo.abs();
}

class ResumoGrupo {
  const ResumoGrupo({
    required this.grupoId,
    required this.grupoNome,
    required this.totalDespesas,
    required this.valorPorPessoa,
    required this.participantes,
  });

  /// Null enquanto o grupo só existe no aparelho.
  final int? grupoId;
  final String grupoNome;
  final double totalDespesas;

  /// Média de exibição: total ÷ nº de participantes atuais. **Não** é a base do
  /// saldo — cada despesa se divide entre os participantes dela.
  final double valorPorPessoa;

  final List<ParticipanteResumo> participantes;

  bool get semDespesas => totalDespesas == 0;

  /// geral quitado — o grupo está fechado.
  bool get tudoQuitado => participantes.every((p) => p.quitado);

  ParticipanteResumo? de(int? usuarioId) {
    for (final participante in participantes) {
      if (participante.usuario.id == usuarioId) {
        return participante;
      }
    }
    return null;
  }
}
