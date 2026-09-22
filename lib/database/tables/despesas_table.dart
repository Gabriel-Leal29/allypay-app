import "package:drift/drift.dart";

import "package:allypay_app/model/sync/estado_sync.dart";

@DataClassName("DespesaLinha")
class Despesas extends Table {
  IntColumn get idLocal => integer().autoIncrement()();
  IntColumn get idRemoto => integer().nullable()();

  IntColumn get grupoLocal => integer()();
  TextColumn get descricao => text()();

  RealColumn get valor => real()();
  DateTimeColumn get data => dateTime()();
  TextColumn get categoria => text().nullable()();
  IntColumn get pagoPorId => integer()();
  TextColumn get pagoPorNome => text()();

  TextColumn get estadoSync => textEnum<EstadoSync>()();
  TextColumn get chaveIdempotencia => text().nullable()();

  // chave composta (1 linha por grupo)
  @override
  List<Set<Column>> get uniqueKeys => [
    {grupoLocal, idRemoto},
  ];
}
