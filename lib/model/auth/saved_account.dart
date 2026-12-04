import "package:allypay_app/model/auth/usuario.dart";

class SavedAccount {
  const SavedAccount({this.id, required this.nome, required this.email});

  final int? id;
  final String nome;
  final String email;

  factory SavedAccount.fromUsuario(Usuario usuario) {
    return SavedAccount(id: usuario.id, nome: usuario.nome, email: usuario.email);
  }

  String get inicial {
    final limpo = nome.trim();
    return limpo.isEmpty ? "?" : limpo.substring(0, 1).toUpperCase();
  }
}
