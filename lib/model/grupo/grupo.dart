import 'package:allypay_app/core/utils/json_parse.dart';
import 'package:allypay_app/model/auth/usuario_resumo.dart';
import 'package:allypay_app/model/sync/estado_sync.dart';

class Grupo {
  const Grupo({
    this.id,
    this.idLocal,
    required this.nomeGrupo,
    required this.dono,
    required this.participantes,
    this.estadoSync = EstadoSync.sincronizado,
    this.chaveIdempotencia,
  });

  /// Id no servidor. Null enquanto o grupo não subiu.
  final int? id;

  /// Identidade do grupo dentro do app: é por ele que a navegação e os
  /// repositórios se referem ao grupo, porque ele existe desde o primeiro
  /// instante e nunca muda. Só vem nulo no intervalo entre ler o JSON da API e
  /// gravar a linha.
  final int? idLocal;

  final String nomeGrupo;

  final UsuarioResumo? dono;

  final List<UsuarioResumo> participantes;

  final EstadoSync estadoSync;

  /// Vai no header `Idempotency-Key` quando este grupo subir.
  final String? chaveIdempotencia;

  bool get pendente => estadoSync.pendente;

  /// Para o selo "Você é o dono" — estrito: grupo sem dono não conta.
  bool ehDono(int? usuarioId) => usuarioId != null && dono?.id == usuarioId;

  /// Pode renomear, excluir e gerir participantes. Grupo sem dono é tratado
  /// como "todos podem"
  bool podeGerenciar(int? usuarioId) => dono == null || ehDono(usuarioId);

  /// Convidar alguém exige buscar o usuário pelo e-mail no servidor, então não
  /// dá para fazer num grupo que ainda nem existe lá.
  bool podeConvidar(int? usuarioId) => podeGerenciar(usuarioId) && id != null;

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
