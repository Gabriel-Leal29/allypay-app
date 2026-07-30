import 'package:allypay_app/core/utils/formatters.dart';
import 'package:allypay_app/core/utils/json_parse.dart';
import 'package:allypay_app/model/auth/usuario_resumo.dart';
import 'package:allypay_app/model/despesa/categoria.dart';

class Despesa {
  const Despesa({
    required this.id,
    required this.descricao,
    required this.valor,
    required this.data,
    required this.categoria,
    required this.grupoId,
    required this.grupoNome,
    required this.pagoPor,
  });

  final int id;
  final String descricao;
  final double valor;
  final DateTime data;

  /// Pode ser nula: a API aceita despesa sem categoria.
  final Categoria? categoria;

  final int grupoId;
  final String grupoNome;
  final UsuarioResumo pagoPor;

  /// Categoria para exibir — cai em "Outros 📦" quando não há uma.
  Categoria get categoriaExibida => categoria ?? Categoria.outros;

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
