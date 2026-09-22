import "package:drift/drift.dart";

import "package:allypay_app/model/pagamento/status_pagamento.dart";
import "package:allypay_app/model/sync/estado_sync.dart";

@DataClassName("PagamentoLinha")
class Pagamentos extends Table {
  IntColumn get idLocal => integer().autoIncrement()();
  IntColumn get idRemoto => integer().nullable()();

  IntColumn get grupoLocal => integer()();
  RealColumn get valor => real()();
  DateTimeColumn get data => dateTime()();

  IntColumn get pagadorId => integer()();
  TextColumn get pagadorNome => text()();
  IntColumn get recebedorId => integer()();
  TextColumn get recebedorNome => text()();

  TextColumn get status => textEnum<StatusPagamento>().withDefault(const Constant("aguardandoConfirmacao"))();

  TextColumn get estadoSync => textEnum<EstadoSync>()();
  TextColumn get chaveIdempotencia => text().nullable()();

  // chave composta (1 linha por grupo)
  @override
  List<Set<Column>> get uniqueKeys => [
    {grupoLocal, idRemoto},
  ];
}
