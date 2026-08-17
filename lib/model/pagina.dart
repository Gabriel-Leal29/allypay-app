import 'package:allypay_app/core/utils/json_parse.dart';

/// Envelope de paginação da API, igual para grupos, despesas e pagamentos.
/// Fica na raiz de `model/` por não pertencer a nenhum domínio.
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

  /// Página que nunca foi buscada — o repositório usa quando não há o que
  /// pedir ao servidor.
  factory Pagina.vazia() => Pagina(
    content: const [],
    page: 0,
    size: 0,
    totalElements: 0,
    totalPages: 0,
    first: true,
    last: true,
  );

  /// Número da próxima página, ou `null` quando esta já é a última.
  int? get proximaPagina => last ? null : page + 1;

  /// O `itemFromJson` é quem sabe ler cada elemento — é o que torna este
  /// envelope reaproveitável por qualquer lista da API.
  factory Pagina.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) itemFromJson,
  ) {
    final itens = json['content'] as List<dynamic>? ?? const [];
    return Pagina(
      content: itens
          .map((e) => itemFromJson(e as Map<String, dynamic>))
          .toList(),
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
