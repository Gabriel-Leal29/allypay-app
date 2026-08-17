import 'package:drift/drift.dart';

import 'package:allypay_app/model/sync/estado_sync.dart';

@DataClassName('PagamentoLinha')
class Pagamentos extends Table {
  IntColumn get idLocal => integer().autoIncrement()();
  IntColumn get idRemoto => integer().nullable().unique()();

  IntColumn get grupoLocal => integer()();
  RealColumn get valor => real()();
  DateTimeColumn get data => dateTime()();

  IntColumn get pagadorId => integer()();
  TextColumn get pagadorNome => text()();
  IntColumn get recebedorId => integer()();
  TextColumn get recebedorNome => text()();

  TextColumn get estadoSync => textEnum<EstadoSync>()();
  TextColumn get chaveIdempotencia => text().nullable()();
  IntColumn get tentativas => integer().withDefault(const Constant(0))();
  TextColumn get ultimoErro => text().nullable()();
}
