import 'package:allypay_app/core/utils/json_parse.dart';

/// Freio contra laço infinito se a API nunca disser que é a última página.
/// 50 × 20 = 1.000 itens, bem acima do uso real.
const limiteDePaginas = 50;

/// Envelope de paginação da API, igual para grupos, despesas e pagamentos.
class Pagina<T> {
  const Pagina({
    required this.content,
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
    required this.first,
    required this.last,
  });

  final List<T> content;
  final int page;
  final int size;
  final int totalElements;
  final int totalPages;
  final bool first;
  final bool last;

  bool get vazia => content.isEmpty;

  /// Página que nunca foi buscada: não há o que pedir ao servidor.
  factory Pagina.vazia() =>
      Pagina(content: const [], page: 0, size: 0, totalElements: 0, totalPages: 0, first: true, last: true);

  int? get proximaPagina => last ? null : page + 1;

  /// A lista inteira coube nesta página.
  bool get unica => first && last;

  /// O `itemFromJson` sabe ler cada elemento — é o que torna o envelope
  /// reaproveitável por qualquer lista da API.
  factory Pagina.fromJson(Map<String, dynamic> json, T Function(Map<String, dynamic>) itemFromJson) {
    final itens = json['content'] as List<dynamic>? ?? const [];
    return Pagina(
      content: itens.map((e) => itemFromJson(e as Map<String, dynamic>)).toList(),
      page: JsonParse.inteiro(json['page']),
      size: JsonParse.inteiro(json['size']),
      totalElements: JsonParse.inteiro(json['totalElements']),
      totalPages: JsonParse.inteiro(json['totalPages']),
      // Na dúvida, "página única": evita paginar no vazio se o campo faltar.
      first: json['first'] as bool? ?? true,
      last: json['last'] as bool? ?? true,
    );
  }
}
