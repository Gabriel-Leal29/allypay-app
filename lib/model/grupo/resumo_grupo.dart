import 'package:allypay_app/core/utils/json_parse.dart';
import 'package:allypay_app/model/auth/usuario_resumo.dart';

class ParticipanteResumo {
  const ParticipanteResumo({
    required this.usuario,
    required this.pagou,
    required this.saldo,
  });

  final UsuarioResumo usuario;

  // Total que essa pessoa colocou em despesas do grupo.
  final double pagou;

  // Positivo = tem a receber; negativo = deve.
  final double saldo;

  // Centavo de arredondamento do rateio não é dívida.
  bool get quitado => saldo.abs() < 0.01;

  bool get aReceber => !quitado && saldo > 0;

  // Sempre positivo — o sinal vira cor e texto na tela, não número negativo.
  double get valorAbsoluto => saldo.abs();

  factory ParticipanteResumo.fromJson(Map<String, dynamic> json) {
    return ParticipanteResumo(
      usuario: UsuarioResumo.fromJson(json['usuario'] as Map<String, dynamic>),
      pagou: JsonParse.decimal(json['pagou']),
      saldo: JsonParse.decimal(json['saldo']),
    );
  }
}

class ResumoGrupo {
  const ResumoGrupo({
    required this.grupoId,
    required this.grupoNome,
    required this.totalDespesas,
    required this.valorPorPessoa,
    required this.participantes,
  });

  final int grupoId;
  final String grupoNome;
  final double totalDespesas;

  // Divisão em partes iguais: total ÷ nº de participantes.
  final double valorPorPessoa;

  final List<ParticipanteResumo> participantes;

  bool get semDespesas => totalDespesas == 0;

  // geral quitado — o grupo está fechado.
  bool get tudoQuitado => participantes.every((p) => p.quitado);

  ParticipanteResumo? de(int? usuarioId) {
    for (final participante in participantes) {
      if (participante.usuario.id == usuarioId) return participante;
    }
    return null;
  }

  factory ResumoGrupo.fromJson(Map<String, dynamic> json) {
    final lista = json['participantes'] as List<dynamic>? ?? const [];
    return ResumoGrupo(
      grupoId: JsonParse.inteiro(json['grupoId']),
      grupoNome: json['grupoNome'] as String? ?? '',
      totalDespesas: JsonParse.decimal(json['totalDespesas']),
      valorPorPessoa: JsonParse.decimal(json['valorPorPessoa']),
      participantes: lista
          .map((e) => ParticipanteResumo.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
