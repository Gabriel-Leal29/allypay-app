import "package:dio/dio.dart";
import "package:drift/drift.dart" show Value;
import "package:drift/native.dart";
import "package:flutter_test/flutter_test.dart";

import "package:allypay_app/core/network/api_exception.dart";
import "package:allypay_app/database/app_database.dart";
import "package:allypay_app/database/repository/grupo_repository.dart";
import "package:allypay_app/database/repository/lembrete_repository.dart";
import "package:allypay_app/model/sync/estado_sync.dart";
import "package:allypay_app/service/api/lembrete_api.dart";
import "package:allypay_app/service/lembrete_service.dart";

const _grupoRemoto = 10;
const _bruna = 8;

class _LembreteApiFake extends LembreteApi {
  _LembreteApiFake() : super(Dio());

  ApiException? falha;

  /// Os pares (grupo remoto, devedor) que chegaram ao servidor.
  final List<(int, int)> enviados = [];

  @override
  Future<void> enviarLembreteDeDivida(int grupoId, int devedorId) async {
    if (falha != null) {
      throw falha!;
    }
    enviados.add((grupoId, devedorId));
  }
}

void main() {
  late AppDatabase db;
  late _LembreteApiFake api;
  late LembreteService service;
  late LembreteRepository lembretes;

  setUp(() {
    db = AppDatabase.paraTeste(NativeDatabase.memory());
    api = _LembreteApiFake();
    lembretes = LembreteRepository(db);
    service = LembreteService(api, lembretes, GrupoRepository(db));
  });
  tearDown(() => db.close());

  Future<int> cadastrarGrupo({int? idRemoto = _grupoRemoto}) {
    return db
        .into(db.grupos)
        .insert(
          GruposCompanion.insert(
            idRemoto: Value(idRemoto),
            usuarioId: 7,
            nomeGrupo: "Viagem",
            estadoSync: idRemoto == null ? EstadoSync.criacaoPendente : EstadoSync.sincronizado,
          ),
        );
  }

  test("manda o lembrete com o id do grupo no servidor e anota o envio", () async {
    final grupoLocal = await cadastrarGrupo();

    await service.lembrar(grupoLocal, _bruna);

    expect(api.enviados, [(_grupoRemoto, _bruna)]);
    expect(await service.lerCacheDeLembretes(grupoLocal), contains(_bruna));
  });

  test("grupo que ainda não subiu nem tenta a rede", () async {
    final grupoLocal = await cadastrarGrupo(idRemoto: null);

    await expectLater(service.lembrar(grupoLocal, _bruna), throwsA(isA<ApiException>()));

    expect(api.enviados, isEmpty);
    expect(await service.lerCacheDeLembretes(grupoLocal), isEmpty);
  });

  test("recusa do servidor não anota nada: o sininho continua disponível", () async {
    final grupoLocal = await cadastrarGrupo();
    api.falha = const ApiException(
      tipo: TipoFalha.dadoInvalido,
      message: "Esta pessoa não deve a você.",
      statusCode: 400,
    );

    await expectLater(service.lembrar(grupoLocal, _bruna), throwsA(isA<ApiException>()));

    expect(await service.lerCacheDeLembretes(grupoLocal), isEmpty);
  });

  test("429 anota mesmo falhando: quem diz que já houve lembrete hoje é o servidor", () async {
    final grupoLocal = await cadastrarGrupo();
    api.falha = const ApiException(
      tipo: TipoFalha.desconhecido,
      message: "Você já lembrou a Bruna hoje.",
      statusCode: 429,
    );

    await expectLater(service.lembrar(grupoLocal, _bruna), throwsA(isA<ApiException>()));

    // O lembrete pode ter saído de outro aparelho — o sininho tem que refletir
    // a resposta do servidor, não o que este aparelho lembra.
    expect(await service.lerCacheDeLembretes(grupoLocal), contains(_bruna));
  });
}
