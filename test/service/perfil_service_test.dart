import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:allypay_app/core/network/api_exception.dart';
import 'package:allypay_app/database/app_database.dart';
import 'package:allypay_app/database/repository/despesa_repository.dart';
import 'package:allypay_app/database/repository/grupo_repository.dart';
import 'package:allypay_app/database/repository/pagamento_repository.dart';
import 'package:allypay_app/database/repository/sincronizacao_repository.dart';
import 'package:allypay_app/model/sync/estado_sync.dart';
import 'package:allypay_app/service/api/usuario_api.dart';
import 'package:allypay_app/service/perfil_service.dart';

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

  Future<void> cadastrarGrupoComDespesa() async {
    final grupoLocal = await db
        .into(db.grupos)
        .insert(
          GruposCompanion.insert(idRemoto: const Value(10), nomeGrupo: 'Viagem', estadoSync: EstadoSync.sincronizado),
        );

    await db
        .into(db.despesas)
        .insert(
          DespesasCompanion.insert(
            grupoLocal: grupoLocal,
            descricao: 'Gasolina',
            valor: 80,
            data: DateTime(2026, 9, 20),
            pagoPorId: 7,
            pagoPorNome: 'Gabriel',
            estadoSync: EstadoSync.sincronizado,
          ),
        );
  }

  test('conta excluída leva o cache do aparelho junto', () async {
    await cadastrarGrupoComDespesa();

    await service.excluirConta('senha123');

    expect(api.senhaRecebida, 'senha123');
    expect(await db.select(db.grupos).get(), isEmpty);
    expect(await db.select(db.despesas).get(), isEmpty);
  });

  test('senha errada não apaga nada', () async {
    await cadastrarGrupoComDespesa();
    api.falha = const ApiException(tipo: TipoFalha.dadoInvalido, message: 'Senha incorreta.', statusCode: 400);

    await expectLater(service.excluirConta('errada'), throwsA(isA<ApiException>()));

    expect(await db.select(db.grupos).get(), hasLength(1));
    expect(await db.select(db.despesas).get(), hasLength(1));
  });
}
