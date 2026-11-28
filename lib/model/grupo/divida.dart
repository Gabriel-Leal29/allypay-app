import "package:allypay_app/model/auth/usuario_resumo.dart";

class Divida {
  const Divida({required this.devedor, required this.credor, required this.valor});

  final UsuarioResumo devedor;
  final UsuarioResumo credor;
  final double valor;

  bool euPago(int? usuarioId) => usuarioId != null && devedor.id == usuarioId;

  bool euRecebo(int? usuarioId) => usuarioId != null && credor.id == usuarioId;

  // qm me deve (quais despesas eu sou o credor)
  static Set<int> devedoresDe(List<Divida> dividas, int? usuarioId) => {
    for (final divida in dividas)
      if (divida.euRecebo(usuarioId)) divida.devedor.id,
  };
}
