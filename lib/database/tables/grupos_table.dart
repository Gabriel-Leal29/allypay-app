import "package:drift/drift.dart";

import "package:allypay_app/model/sync/estado_sync.dart";

@DataClassName("GrupoLinha")
class Grupos extends Table {
  IntColumn get idLocal => integer().autoIncrement()();
  IntColumn get idRemoto => integer().nullable()();

  // De quem é esta linha do banco
  IntColumn get usuarioId => integer().nullable()();

  TextColumn get nomeGrupo => text()();
  IntColumn get donoId => integer().nullable()();
  TextColumn get donoNome => text().nullable()();

  TextColumn get estadoSync => textEnum<EstadoSync>()();
  TextColumn get chaveIdempotencia => text().nullable()();

  // O mesmo grupo do servidor cabe uma vez por usuário do aparelho
  @override
  List<Set<Column>> get uniqueKeys => [
    {usuarioId, idRemoto},
  ];
}
