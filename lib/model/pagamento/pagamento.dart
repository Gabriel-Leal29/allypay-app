import 'package:allypay_app/core/utils/formatters.dart';
import 'package:allypay_app/core/utils/json_parse.dart';
import 'package:allypay_app/model/auth/usuario_resumo.dart';

class Pagamento {
  const Pagamento({
    required this.id,
    required this.valor,
    required this.data,
    required this.grupoId,
    required this.grupoNome,
    required this.pagador,
    required this.recebedor,
  });

  final int id;
  final double valor;
  final DateTime data;
  final int grupoId;
  final String grupoNome;
  final UsuarioResumo pagador;
  final UsuarioResumo recebedor;

  // Só quem registrou pode estornar (403 para os demais).
  bool podeEstornar(int? usuarioId) =>
      usuarioId != null && pagador.id == usuarioId;

  factory Pagamento.fromJson(Map<String, dynamic> json) {
    return Pagamento(
      id: JsonParse.inteiro(json['id']),
      valor: JsonParse.decimal(json['valor']),
      data: Formatters.dataDaApi(json['data'] as String),
      grupoId: JsonParse.inteiro(json['grupoId']),
      grupoNome: json['grupoNome'] as String? ?? '',
      pagador: UsuarioResumo.fromJson(json['pagador'] as Map<String, dynamic>),
      recebedor: UsuarioResumo.fromJson(
        json['recebedor'] as Map<String, dynamic>,
      ),
    );
  }
}
