# database

Persistência **local** do app (etapa offline do TCC).

- `repository/` — repositórios que leem e gravam no banco do aparelho. Diferente
  de `service/`, que fala com a API por HTTP: um provider pode combinar os dois
  (lê do repository quando está offline, sincroniza pelo service quando volta).
- Aqui também entrará a classe de **migrations** do banco local.

Vazio por enquanto — a etapa offline vem depois de grupos, despesas e acertos.
