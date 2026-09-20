import "package:allypay_app/model/auth/usuario.dart";

/// Conta lembrada no aparelho para o card "toque para entrar" da tela de login.
///
/// Guarda só o suficiente para exibir e pré-preencher o e-mail; **não** guarda
/// senha. Sobrevive ao logout (some apenas em "Esquecer esta conta").
class SavedAccount {
  const SavedAccount({this.id, required this.nome, required this.email});

  final int? id;
  final String nome;
  final String email;

  factory SavedAccount.fromUsuario(Usuario usuario) {
    return SavedAccount(id: usuario.id, nome: usuario.nome, email: usuario.email);
  }

  /// Primeira letra do nome para o avatar do card (fallback: "?").
  String get inicial {
    final limpo = nome.trim();
    return limpo.isEmpty ? "?" : limpo.substring(0, 1).toUpperCase();
  }
}
