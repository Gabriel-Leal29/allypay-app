import 'package:drift/drift.dart';

import 'package:allypay_app/model/sync/estado_sync.dart';

@DataClassName('DespesaLinha')
class Despesas extends Table {

  IntColumn get idLocal => integer().autoIncrement()();
  IntColumn get idRemoto => integer().nullable().unique()();

  IntColumn get grupoLocal => integer()();
  TextColumn get descricao => text()();

  RealColumn get valor => real()();
  DateTimeColumn get data => dateTime()();
  TextColumn get categoria => text().nullable()();
  IntColumn get pagoPorId => integer()();
  TextColumn get pagoPorNome => text()();

  TextColumn get estadoSync => textEnum<EstadoSync>()();
  TextColumn get chaveIdempotencia => text().nullable()();
  IntColumn get tentativas => integer().withDefault(const Constant(0))();
  TextColumn get ultimoErro => text().nullable()();
}
