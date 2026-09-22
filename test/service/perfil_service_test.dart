import "package:dio/dio.dart";
import "package:drift/drift.dart" show Value;
import "package:drift/native.dart";
import "package:flutter_test/flutter_test.dart";

import "package:allypay_app/core/network/api_exception.dart";
import "package:allypay_app/database/app_database.dart";
import "package:allypay_app/database/repository/despesa_repository.dart";
import "package:allypay_app/database/repository/grupo_repository.dart";
import "package:allypay_app/database/repository/pagamento_repository.dart";
import "package:allypay_app/database/repository/sincronizacao_repository.dart";
import "package:allypay_app/model/sync/estado_sync.dart";
import "package:allypay_app/service/api/usuario_api.dart";
import "package:allypay_app/service/perfil_service.dart";

const _gabriel = 7;
const _bruna = 8;

class _UsuarioApiFake extends UsuarioApi {
  _UsuarioApiFake() : super(Dio());

  String? senhaRecebida;
  ApiException? falha;

  @override
  Future<void> enviarExclusaoDaConta(String senha) async {
    senhaRecebida = senha;
    if (falha != null) {
      throw falha!;
    }
  }
}

void main() {
  late AppDatabase db;
  late _UsuarioApiFake api;
  late PerfilService service;

  setUp(() {
    db = AppDatabase.paraTeste(NativeDatabase.memory());
    api = _UsuarioApiFake();
    service = PerfilService(
      api,
      GrupoRepository(db),
      DespesaRepository(db),
      PagamentoRepository(db),
      SincronizacaoRepository(db),
    );
  });
  tearDown(() => db.close());

  Future<void> cadastrarGrupoComDespesa({int usuarioId = _gabriel, int idRemoto = 10}) async {
    final grupoLocal = await db
        .into(db.grupos)
        .insert(
          GruposCompanion.insert(
            idRemoto: Value(idRemoto),
            usuarioId: Value(usuarioId),
            nomeGrupo: "Viagem",
            estadoSync: EstadoSync.sincronizado,
          ),
        );

    await db
        .into(db.despesas)
        .insert(
          DespesasCompanion.insert(
            grupoLocal: grupoLocal,
            descricao: "Gasolina",
            valor: 80,
            data: DateTime(2026, 9, 20),
            pagoPorId: usuarioId,
            pagoPorNome: "Gabriel",
            estadoSync: EstadoSync.sincronizado,
          ),
        );
  }

  test("conta excluída leva o cache dela junto", () async {
    await cadastrarGrupoComDespesa();

    await service.excluirConta("senha123", _gabriel);

    expect(api.senhaRecebida, "senha123");
    expect(await db.select(db.grupos).get(), isEmpty);
    expect(await db.select(db.despesas).get(), isEmpty);
  });

  test("o cache de outra conta do aparelho não é tocado", () async {
    await cadastrarGrupoComDespesa();
    await cadastrarGrupoComDespesa(usuarioId: _bruna, idRemoto: 20);

    await service.excluirConta("senha123", _gabriel);

    expect((await db.select(db.grupos).get()).map((g) => g.usuarioId), [_bruna]);
    expect(await db.select(db.despesas).get(), hasLength(1));
  });

  test("senha errada não apaga nada", () async {
    await cadastrarGrupoComDespesa();
    api.falha = const ApiException(tipo: TipoFalha.dadoInvalido, message: "Senha incorreta.", statusCode: 400);

    await expectLater(service.excluirConta("errada", _gabriel), throwsA(isA<ApiException>()));

    expect(await db.select(db.grupos).get(), hasLength(1));
    expect(await db.select(db.despesas).get(), hasLength(1));
  });
}
