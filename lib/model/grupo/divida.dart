import 'package:allypay_app/core/utils/json_parse.dart';
import 'package:allypay_app/model/auth/usuario_resumo.dart';

class Divida {
  const Divida({
    required this.devedor,
    required this.credor,
    required this.valor,
  });

  final UsuarioResumo devedor;
  final UsuarioResumo credor;
  final double valor;

  // Só quem deve pode registrar o acerto (o pagador é o usuário logado).
  bool euPago(int? usuarioId) => usuarioId != null && devedor.id == usuarioId;

  bool euRecebo(int? usuarioId) => usuarioId != null && credor.id == usuarioId;

  factory Divida.fromJson(Map<String, dynamic> json) {
    return Divida(
      devedor: UsuarioResumo.fromJson(json['devedor'] as Map<String, dynamic>),
      credor: UsuarioResumo.fromJson(json['credor'] as Map<String, dynamic>),
      valor: JsonParse.decimal(json['valor']),
    );
  }
}
