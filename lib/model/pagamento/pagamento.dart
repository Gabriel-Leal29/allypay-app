import "package:allypay_app/core/utils/formatters.dart";
import "package:allypay_app/core/utils/json_parse.dart";
import "package:allypay_app/model/auth/usuario_resumo.dart";
import "package:allypay_app/model/pagamento/status_pagamento.dart";
import "package:allypay_app/model/sync/estado_sync.dart";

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
    this.status = StatusPagamento.aguardandoConfirmacao,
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

  final StatusPagamento status;

  final EstadoSync estadoSync;

  final String? chaveIdempotencia;

  bool get pendente => estadoSync.pendente;

  // Só entra no saldo depois que o recebedor confirma.
  bool get abateDivida => status == StatusPagamento.confirmado;

  // Quem decide é o recebedor, e só enquanto ninguém decidiu ainda.
  // Exige o acerto já no servidor
  bool podeDecidirRecebimento(int? usuarioId) =>
      id != null && usuarioId != null && recebedor.id == usuarioId && status == StatusPagamento.aguardandoConfirmacao;

  bool podeEstornar(int? usuarioId, {bool recebedorInativo = false}) {
    if (idLocal == null || usuarioId == null || pagador.id != usuarioId) {
      return false;
    }
    return status != StatusPagamento.confirmado || recebedorInativo;
  }

  Pagamento copyWith({int? id, double? valor, DateTime? data, StatusPagamento? status, EstadoSync? estadoSync}) {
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
      status: status ?? this.status,
      estadoSync: estadoSync ?? this.estadoSync,
      chaveIdempotencia: chaveIdempotencia,
    );
  }

  static int maisRecentePrimeiro(Pagamento a, Pagamento b) {
    final porData = b.data.compareTo(a.data);
    if (porData != 0) {
      return porData;
    }
    if ((a.id == null) != (b.id == null)) {
      return a.id == null ? -1 : 1;
    }
    return (b.id ?? 0).compareTo(a.id ?? 0);
  }

  factory Pagamento.fromJson(Map<String, dynamic> json) {
    return Pagamento(
      id: JsonParse.inteiro(json["id"]),
      valor: JsonParse.decimal(json["valor"]),
      data: Formatters.dataDaApi(json["data"] as String),
      grupoId: JsonParse.inteiro(json["grupoId"]),
      grupoNome: json["grupoNome"] as String? ?? "",
      pagador: UsuarioResumo.fromJson(json["pagador"] as Map<String, dynamic>),
      recebedor: UsuarioResumo.fromJson(json["recebedor"] as Map<String, dynamic>),
      status: StatusPagamento.deJson(json["status"]),
    );
  }
}
