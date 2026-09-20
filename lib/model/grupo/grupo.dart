import "package:allypay_app/core/utils/json_parse.dart";
import "package:allypay_app/model/auth/usuario_resumo.dart";
import "package:allypay_app/model/sync/estado_sync.dart";

/// Sentinela do [Grupo.copyWith]: separa "não passei" de "passei null".
const Object _naoInformado = Object();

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

  /// Identidade do grupo dentro do app: existe desde o primeiro instante e
  /// nunca muda, então navegação e repositórios se referem ao grupo por ele. Só
  /// vem nulo entre ler o JSON da API e gravar a linha.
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
  /// como "todos podem".
  bool podeGerenciar(int? usuarioId) => dono == null || ehDono(usuarioId);

  /// Convidar alguém exige buscar o usuário pelo e-mail no servidor, então não
  /// dá para fazer num grupo que ainda nem existe lá.
  bool podeConvidar(int? usuarioId) => podeGerenciar(usuarioId) && id != null;

  /// Só os campos que uma escrita muda. O resto é identidade da linha.
  Grupo copyWith({
    int? id,
    String? nomeGrupo,
    // `Object?` porque grupo antigo da API pode vir sem dono.
    Object? dono = _naoInformado,
    List<UsuarioResumo>? participantes,
    EstadoSync? estadoSync,
  }) {
    return Grupo(
      id: id ?? this.id,
      idLocal: idLocal,
      nomeGrupo: nomeGrupo ?? this.nomeGrupo,
      dono: identical(dono, _naoInformado) ? this.dono : dono as UsuarioResumo?,
      participantes: participantes ?? this.participantes,
      estadoSync: estadoSync ?? this.estadoSync,
      chaveIdempotencia: chaveIdempotencia,
    );
  }

  factory Grupo.fromJson(Map<String, dynamic> json) {
    final lista = json["participantes"] as List<dynamic>? ?? const [];
    final dono = json["dono"];
    return Grupo(
      id: JsonParse.inteiro(json["id"]),
      nomeGrupo: json["nomeGrupo"] as String? ?? "",
      dono: dono == null ? null : UsuarioResumo.fromJson(dono as Map<String, dynamic>),
      participantes: lista.map((e) => UsuarioResumo.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}
