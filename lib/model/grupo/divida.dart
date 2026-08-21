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

  /// Só quem deve pode registrar o acerto (o pagador é o usuário logado).
  bool euPago(int? usuarioId) => usuarioId != null && devedor.id == usuarioId;

  bool euRecebo(int? usuarioId) => usuarioId != null && credor.id == usuarioId;

}
