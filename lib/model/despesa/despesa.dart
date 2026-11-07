import "package:allypay_app/core/utils/formatters.dart";
import "package:allypay_app/core/utils/json_parse.dart";
import "package:allypay_app/model/auth/usuario_resumo.dart";
import "package:allypay_app/model/despesa/categoria.dart";
import "package:allypay_app/model/sync/estado_sync.dart";

/// Sentinela do [Despesa.copyWith]: separa "não passei" de "passei null".
const Object _naoInformada = Object();

class Despesa {
  const Despesa({
    this.id,
    this.idLocal,
    required this.descricao,
    required this.valor,
    required this.data,
    required this.categoria,
    required this.grupoId,
    this.grupoLocal,
    required this.grupoNome,
    required this.pagoPor,
    required this.participantesIds,
    this.estadoSync = EstadoSync.sincronizado,
    this.chaveIdempotencia,
  });

  /// Id no servidor. Null enquanto a despesa não subiu.
  final int? id;

  /// Id no banco do aparelho. Null só entre ler o JSON da API e gravar a linha.
  final int? idLocal;

  final String descricao;
  final double valor;
  final DateTime data;

  final Categoria? categoria;

  /// Id do grupo no servidor; null enquanto o grupo só existe no aparelho.
  final int? grupoId;

  /// Id do grupo no aparelho — é por ele que o envio descobre para qual grupo
  /// a despesa vai, mesmo que o grupo ainda não exista na API.
  final int? grupoLocal;
  final String grupoNome;
  final UsuarioResumo pagoPor;

  /// Quem divide **esta** despesa
  final List<int> participantesIds;

  final EstadoSync estadoSync;

  /// Vai no header `Idempotency-Key` quando esta despesa subir.
  final String? chaveIdempotencia;

  /// Categoria para exibir — cai em "Outros 📦" quando não há uma.
  Categoria get categoriaExibida => categoria ?? Categoria.outros;

  bool get pendente => estadoSync.pendente;

  /// Quem ficou de fora não deve nada desta despesa.
  bool divide(int usuarioId) => participantesIds.contains(usuarioId);

  /// Editar e excluir valem offline: o que exige dono é a autoria.
  bool podeEditar(int? usuarioId) => idLocal != null && pagoPor.id == usuarioId;

  /// Só os campos que uma escrita muda. O resto é identidade da linha e não
  /// muda depois que ela nasce.
  Despesa copyWith({
    int? id,
    String? descricao,
    double? valor,
    DateTime? data,
    // `Object?` porque a categoria pode virar null de verdade ao editar.
    Object? categoria = _naoInformada,
    // Só a sincronização mexe: é o snapshot do servidor vindo por cima.
    List<int>? participantesIds,
    EstadoSync? estadoSync,
  }) {
    return Despesa(
      id: id ?? this.id,
      idLocal: idLocal,
      descricao: descricao ?? this.descricao,
      valor: valor ?? this.valor,
      data: data ?? this.data,
      categoria: identical(categoria, _naoInformada) ? this.categoria : categoria as Categoria?,
      grupoId: grupoId,
      grupoLocal: grupoLocal,
      grupoNome: grupoNome,
      pagoPor: pagoPor,
      participantesIds: participantesIds ?? this.participantesIds,
      estadoSync: estadoSync ?? this.estadoSync,
      chaveIdempotencia: chaveIdempotencia,
    );
  }

  /// Mesma ordem da API (`data,id` desc). Despesa pendente ainda não tem id e
  /// é, por definição, a mais nova do dia: fica no topo.
  static int maisRecentePrimeiro(Despesa a, Despesa b) {
    final porData = b.data.compareTo(a.data);
    if (porData != 0) {
      return porData;
    }
    if ((a.id == null) != (b.id == null)) {
      return a.id == null ? -1 : 1;
    }
    return (b.id ?? 0).compareTo(a.id ?? 0);
  }

  factory Despesa.fromJson(Map<String, dynamic> json) {
    final divididaPor = json["participantesIds"] as List<dynamic>? ?? const [];

    return Despesa(
      id: JsonParse.inteiro(json["id"]),
      descricao: json["descricao"] as String? ?? "",
      valor: JsonParse.decimal(json["valor"]),
      data: Formatters.dataDaApi(json["data"] as String),
      categoria: Categoria.deJson(json["categoria"]),
      // Recurso aninhado no grupo: id e nome do grupo não vêm no JSON. Quem
      // preenche os dois é o repository, pelo grupo em cache.
      grupoId: null,
      grupoNome: "",
      pagoPor: UsuarioResumo.fromJson(json["pagoPor"] as Map<String, dynamic>),
      participantesIds: divididaPor.map(JsonParse.inteiro).whereType<int>().toList(),
    );
  }
}
