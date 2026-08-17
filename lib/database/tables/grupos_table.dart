import 'package:drift/drift.dart';

import 'package:allypay_app/model/sync/estado_sync.dart';

@DataClassName('GrupoLinha')
class Grupos extends Table {
  IntColumn get idLocal => integer().autoIncrement()();
  IntColumn get idRemoto => integer().nullable().unique()();

  TextColumn get nomeGrupo => text()();
  IntColumn get donoId => integer().nullable()();
  TextColumn get donoNome => text().nullable()();

  TextColumn get estadoSync => textEnum<EstadoSync>()();
  TextColumn get chaveIdempotencia => text().nullable()();
  IntColumn get tentativas => integer().withDefault(const Constant(0))();
  TextColumn get ultimoErro => text().nullable()();
}
