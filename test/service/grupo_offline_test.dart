import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:allypay_app/core/network/api_exception.dart';
import 'package:allypay_app/database/app_database.dart';
import 'package:allypay_app/database/repository/despesa_repository.dart';
import 'package:allypay_app/database/repository/grupo_repository.dart';
import 'package:allypay_app/model/auth/usuario_resumo.dart';
import 'package:allypay_app/model/despesa/despesa.dart';
import 'package:allypay_app/model/grupo/grupo.dart';
import 'package:allypay_app/model/pagina.dart';
import 'package:allypay_app/model/sync/estado_sync.dart';
import 'package:allypay_app/service/api/despesa_api.dart';
import 'package:allypay_app/service/api/grupo_api.dart';
import 'package:allypay_app/service/despesa_service.dart';
import 'package:allypay_app/service/grupo_service.dart';

const _dono = UsuarioResumo(id: 7, nome: 'Gabriel');

const _semRede = ApiException(
  tipo: TipoFalha.semConexao,
  message: 'Sem conexão com o servidor.',
);

class _GrupoApiFake extends GrupoApi {
  _GrupoApiFake() : super(Dio());

  Object? falhaAoCriar;
  final chavesRecebidas = <String?>[];
  int proximoId = 50;

  @override
  Future<Pagina<Grupo>> baixarPaginaDeGrupos({int page = 0, int size = 20}) {
    return Future.value(Pagina.vazia());
  }

  @override
  Future<Grupo> enviarCriacaoDeGrupo(
    String nomeGrupo, {
    String? chaveIdempotencia,
  }) async {
    chavesRecebidas.add(chaveIdempotencia);
    if (falhaAoCriar != null) throw falhaAoCriar!;
    return Grupo(
      id: proximoId++,
      nomeGrupo: nomeGrupo,
      dono: _dono,
      participantes: const [_dono],
    );
  }
}

class _DespesaApiFake extends DespesaApi {
  _DespesaApiFake() : super(Dio());

  final criadasNoGrupo = <int>[];

  @override
  Future<Pagina<Despesa>> baixarPaginaDeDespesas(
    int grupoId, {
    int page = 0,
    int size = 20,
  }) {
    return Future.value(Pagina.vazia());
  }

  @override
  Future<Despesa> enviarCriacaoDeDespesa(
    int grupoId, {
    required String descricao,
    required double valor,
    DateTime? data,
    dynamic categoria,
    String? chaveIdempotencia,
  }) async {
    criadasNoGrupo.add(grupoId);
    return Despesa(
      id: 900 + criadasNoGrupo.length,
      descricao: descricao,
      valor: valor,
      data: data ?? DateTime(2026, 8, 2),
      categoria: null,
      grupoId: grupoId,
      grupoNome: 'Viagem',
      pagoPor: _dono,
    );
  }
}

void main() {
  late AppDatabase db;
  late _GrupoApiFake grupoApi;
  late _DespesaApiFake despesaApi;
  late GrupoService grupos;
  late DespesaService despesas;

  setUp(() {
    db = AppDatabase.paraTeste(NativeDatabase.memory());
    grupoApi = _GrupoApiFake();
    despesaApi = _DespesaApiFake();
    final gruposRepository = GrupoRepository(db);
    grupos = GrupoService(grupoApi, gruposRepository);
    despesas = DespesaService(
      despesaApi,
      DespesaRepository(db),
      gruposRepository,
    );
  });
  tearDown(() => db.close());

  test('online: o grupo sobe na hora', () async {
    final grupo = await grupos.criar('Viagem', dono: _dono);

    expect(grupo.id, 50);
    expect(grupo.pendente, isFalse);
    expect(grupo.participantes.single.nome, 'Gabriel');
  });

  test('offline: o grupo existe no aparelho, com você dentro', () async {
    grupoApi.falhaAoCriar = _semRede;

    final grupo = await grupos.criar('Viagem', dono: _dono);

    expect(grupo.id, isNull);
    expect(grupo.idLocal, isNotNull);
    expect(grupo.pendente, isTrue);
    expect(grupo.ehDono(_dono.id), isTrue);
    expect(grupo.participantes.single.id, _dono.id);
    expect((await grupos.lerCache()).single.nomeGrupo, 'Viagem');
  });

  test('convidar alguém não é oferecido enquanto ele não sobe', () async {
    grupoApi.falhaAoCriar = _semRede;
    final grupo = await grupos.criar('Viagem', dono: _dono);

    expect(grupo.podeGerenciar(_dono.id), isTrue);
    expect(grupo.podeConvidar(_dono.id), isFalse);
  });

  test('despesa em grupo pendente espera o grupo subir', () async {
    grupoApi.falhaAoCriar = _semRede;
    final grupo = await grupos.criar('Viagem', dono: _dono);

    final despesa = await despesas.criar(
      grupo.idLocal!,
      autor: _dono,
      descricao: 'Gasolina',
      valor: 30,
    );

    // Nem tentou: sem id remoto do grupo, não há URL para onde mandar.
    expect(despesaApi.criadasNoGrupo, isEmpty);
    expect(despesa.pendente, isTrue);
  });

  test('quando o grupo sobe, a despesa dele encontra o caminho', () async {
    grupoApi.falhaAoCriar = _semRede;
    final grupo = await grupos.criar('Viagem', dono: _dono);
    await despesas.criar(
      grupo.idLocal!,
      autor: _dono,
      descricao: 'Gasolina',
      valor: 30,
    );

    grupoApi.falhaAoCriar = null;
    await grupos.enviarPendentes();
    await despesas.enviarPendentes(grupo.idLocal!);

    // A despesa foi criada no id que o servidor devolveu para o grupo.
    expect(despesaApi.criadasNoGrupo, [50]);

    final linha = await db.select(db.despesas).getSingle();
    expect(linha.estadoSync, EstadoSync.sincronizado);
    expect(linha.idRemoto, 901);
  });

  test('o idLocal do grupo não muda quando ele sobe', () async {
    grupoApi.falhaAoCriar = _semRede;
    final grupo = await grupos.criar('Viagem', dono: _dono);
    final idLocalAntes = grupo.idLocal;

    grupoApi.falhaAoCriar = null;
    await grupos.enviarPendentes();

    final depois = await grupos.lerCachePorId(idLocalAntes!);
    expect(depois!.idLocal, idLocalAntes);
    expect(depois.id, 50);
  });

  test('excluir grupo pendente leva as despesas dele junto', () async {
    grupoApi.falhaAoCriar = _semRede;
    final grupo = await grupos.criar('Viagem', dono: _dono);
    await despesas.criar(
      grupo.idLocal!,
      autor: _dono,
      descricao: 'Gasolina',
      valor: 30,
    );

    await grupos.excluir(grupo.idLocal!);

    expect(await db.select(db.grupos).get(), isEmpty);
    expect(await db.select(db.despesas).get(), isEmpty);
    expect(await db.select(db.participantes).get(), isEmpty);
  });
}
