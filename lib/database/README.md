# database

Persistência **local** do app (drift/SQLite) — a base do offline-first.

- `tables/` — as tabelas do drift. Mudou uma? `fvm dart run build_runner build`, subir o
  `schemaVersion` e escrever a migração no `app_database.dart`.
- `repository/` — só lê e grava no banco do aparelho e devolve **model**, nunca linha do drift.
  Não fala com a API nem decide nada: quem decide o que grava, o que sobe e em que ordem é o
  `service/`.

As regras da fila de sincronização (`EstadoSync`, o que pode ser apagado) estão no CLAUDE.md,
seção "Offline-first".
