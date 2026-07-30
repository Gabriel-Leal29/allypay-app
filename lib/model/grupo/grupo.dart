import 'package:allypay_app/core/utils/json_parse.dart';
import 'package:allypay_app/model/auth/usuario_resumo.dart';

class Grupo {
  const Grupo({
    required this.id,
    required this.nomeGrupo,
    required this.dono,
    required this.participantes,
  });

  final int id;
  final String nomeGrupo;

  /// Null em grupos antigos, criados antes de o back registrar o criador.
  final UsuarioResumo? dono;

  final List<UsuarioResumo> participantes;

  /// Para o selo "Você é o dono" — estrito: grupo sem dono não conta.
  bool ehDono(int? usuarioId) => usuarioId != null && dono?.id == usuarioId;

  /// Pode renomear, excluir e gerir participantes. Grupo sem dono é tratado
  /// como "todos podem", que é o comportamento do back.
  bool podeGerenciar(int? usuarioId) => dono == null || ehDono(usuarioId);

  factory Grupo.fromJson(Map<String, dynamic> json) {
    final lista = json['participantes'] as List<dynamic>? ?? const [];
    final dono = json['dono'];
    return Grupo(
      id: JsonParse.inteiro(json['id']),
      nomeGrupo: json['nomeGrupo'] as String? ?? '',
      dono: dono == null
          ? null
          : UsuarioResumo.fromJson(dono as Map<String, dynamic>),
      participantes: lista
          .map((e) => UsuarioResumo.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
