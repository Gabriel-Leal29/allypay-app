class Usuario {
  const Usuario({
    required this.id,
    required this.nome,
    required this.email,
    this.fotoUrl,
  });

  final int id;
  final String nome;
  final String email;
  final String? fotoUrl;

  factory Usuario.fromJson(Map<String, dynamic> json) {
    return Usuario(
      id: (json['id'] as num).toInt(),
      nome: json['nome'] as String,
      email: json['email'] as String,
      fotoUrl: json['fotoUrl'] as String?,
    );
  }
}
