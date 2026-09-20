import "package:allypay_app/core/utils/json_parse.dart";

class UsuarioResumo {
  const UsuarioResumo({required this.id, required this.nome, this.fotoUrl, this.ativo = true});

  final int id;
  final String nome;
  final String? fotoUrl;

  /// Conta excluída continua aparecendo no histórico, como "Usuário excluído",
  /// mas não entra em despesa nova.
  final bool ativo;

  factory UsuarioResumo.fromJson(Map<String, dynamic> json) {
    return UsuarioResumo(
      id: JsonParse.inteiro(json["id"]),
      nome: json["nome"] as String? ?? "",
      fotoUrl: json["fotoUrl"] as String?,
      ativo: json["ativo"] as bool? ?? true,
    );
  }

  /// Primeira letra do nome, para o avatar circular das listas.
  String get inicial {
    final limpo = nome.trim();
    return limpo.isEmpty ? "?" : limpo[0].toUpperCase();
  }
}
