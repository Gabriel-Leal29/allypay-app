import "package:allypay_app/model/auth/usuario_resumo.dart";

class Divida {
  const Divida({required this.devedor, required this.credor, required this.valor});

  final UsuarioResumo devedor;
  final UsuarioResumo credor;
  final double valor;

  /// Só quem deve pode registrar o acerto (o pagador é o usuário logado).
  bool euPago(int? usuarioId) => usuarioId != null && devedor.id == usuarioId;

  bool euRecebo(int? usuarioId) => usuarioId != null && credor.id == usuarioId;

  /// Quem paga **você**. Não é o mesmo que "quem está devendo" no saldo: com
  /// três pessoas, alguém pode estar negativo e pagar a outro credor.
  static Set<int> devedoresDe(List<Divida> dividas, int? usuarioId) => {
    for (final divida in dividas)
      if (divida.euRecebo(usuarioId)) divida.devedor.id,
  };
}
