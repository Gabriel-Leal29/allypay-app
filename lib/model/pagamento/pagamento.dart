import 'package:allypay_app/core/utils/formatters.dart';
import 'package:allypay_app/core/utils/json_parse.dart';
import 'package:allypay_app/model/auth/usuario_resumo.dart';
import 'package:allypay_app/model/sync/estado_sync.dart';

class Pagamento {
  const Pagamento({
    this.id,
    this.idLocal,
    required this.valor,
    required this.data,
    required this.grupoId,
    this.grupoLocal,
    required this.grupoNome,
    required this.pagador,
    required this.recebedor,
    this.estadoSync = EstadoSync.sincronizado,
    this.chaveIdempotencia,
  });

  final int? id;

  final int? idLocal;

  final double valor;
  final DateTime data;

  /// Id do grupo no servidor; null enquanto o grupo só existe no aparelho.
  final int? grupoId;

  /// Id do grupo no aparelho — é por ele que o envio descobre para qual grupo
  /// o acerto vai, mesmo que o grupo ainda não exista na API.
  final int? grupoLocal;

  final String grupoNome;
  final UsuarioResumo pagador;
  final UsuarioResumo recebedor;

  final EstadoSync estadoSync;

  final String? chaveIdempotencia;

  bool get pendente => estadoSync.pendente;

  /// Só quem registrou pode estornar (403 para os demais).
  bool podeEstornar(int? usuarioId) => idLocal != null && usuarioId != null && pagador.id == usuarioId;

  Pagamento copyWith({int? id, double? valor, DateTime? data, EstadoSync? estadoSync}) {
    return Pagamento(
      id: id ?? this.id,
      idLocal: idLocal,
      valor: valor ?? this.valor,
      data: data ?? this.data,
      grupoId: grupoId,
      grupoLocal: grupoLocal,
      grupoNome: grupoNome,
      pagador: pagador,
      recebedor: recebedor,
      estadoSync: estadoSync ?? this.estadoSync,
      chaveIdempotencia: chaveIdempotencia,
    );
  }

  static int maisRecentePrimeiro(Pagamento a, Pagamento b) {
    final porData = b.data.compareTo(a.data);
    if (porData != 0) return porData;
    if ((a.id == null) != (b.id == null)) return a.id == null ? -1 : 1;
    return (b.id ?? 0).compareTo(a.id ?? 0);
  }

  factory Pagamento.fromJson(Map<String, dynamic> json) {
    return Pagamento(
      id: JsonParse.inteiro(json['id']),
      valor: JsonParse.decimal(json['valor']),
      data: Formatters.dataDaApi(json['data'] as String),
      grupoId: JsonParse.inteiro(json['grupoId']),
      grupoNome: json['grupoNome'] as String? ?? '',
      pagador: UsuarioResumo.fromJson(json['pagador'] as Map<String, dynamic>),
      recebedor: UsuarioResumo.fromJson(json['recebedor'] as Map<String, dynamic>),
    );
  }
}
