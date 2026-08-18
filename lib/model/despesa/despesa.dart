import 'package:allypay_app/core/utils/formatters.dart';
import 'package:allypay_app/core/utils/json_parse.dart';
import 'package:allypay_app/model/auth/usuario_resumo.dart';
import 'package:allypay_app/model/despesa/categoria.dart';
import 'package:allypay_app/model/sync/estado_sync.dart';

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
    this.estadoSync = EstadoSync.sincronizado,
    this.chaveIdempotencia,
  });

  /// Id no servidor. Null enquanto a despesa não subiu.
  final int? id;

  /// Id no banco do aparelho. Null só no intervalo entre ler o JSON da API e
  /// gravar a linha.
  final int? idLocal;

  final String descricao;
  final double valor;
  final DateTime data;

  /// Pode ser nula: a API aceita despesa sem categoria.
  final Categoria? categoria;

  // Id do grupo no servidor; null enquanto o grupo só existe no aparelho.
  final int? grupoId;

  /// Id do grupo no aparelho — é por ele que o envio descobre para qual grupo
  /// a despesa vai, mesmo que o grupo ainda não exista na API.
  final int? grupoLocal;
  final String grupoNome;
  final UsuarioResumo pagoPor;

  final EstadoSync estadoSync;

  /// Vai no header `Idempotency-Key` quando esta despesa subir.
  final String? chaveIdempotencia;


  /// Categoria para exibir — cai em "Outros 📦" quando não há uma.
  Categoria get categoriaExibida => categoria ?? Categoria.outros;

  bool get pendente => estadoSync.pendente;

  // Editar e excluir valem offline: o que exige dono é a autoria.
  bool podeEditar(int? usuarioId) =>
      idLocal != null && pagoPor.id == usuarioId;

  /// Mesma ordem da API (`data,id` desc). Despesa pendente ainda não tem id e
  /// é, por definição, a mais nova do dia: fica no topo.
  static int maisRecentePrimeiro(Despesa a, Despesa b) {
    final porData = b.data.compareTo(a.data);
    if (porData != 0) return porData;
    if ((a.id == null) != (b.id == null)) return a.id == null ? -1 : 1;
    return (b.id ?? 0).compareTo(a.id ?? 0);
  }

  factory Despesa.fromJson(Map<String, dynamic> json) {
    return Despesa(
      id: JsonParse.inteiro(json['id']),
      descricao: json['descricao'] as String? ?? '',
      valor: JsonParse.decimal(json['valor']),
      data: Formatters.dataDaApi(json['data'] as String),
      categoria: Categoria.deJson(json['categoria']),
      grupoId: JsonParse.inteiro(json['grupoId']),
      grupoNome: json['grupoNome'] as String? ?? '',
      pagoPor: UsuarioResumo.fromJson(json['pagoPor'] as Map<String, dynamic>),
    );
  }
}
