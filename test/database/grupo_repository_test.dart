import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:allypay_app/database/app_database.dart';
import 'package:allypay_app/database/repository/grupo_repository.dart';
import 'package:allypay_app/model/auth/usuario_resumo.dart';
import 'package:allypay_app/model/grupo/grupo.dart';
import 'package:allypay_app/model/pagina.dart';
import 'package:allypay_app/model/sync/estado_sync.dart';
import 'package:allypay_app/service/grupo_service.dart';

class _GrupoServiceFake extends GrupoService {
  _GrupoServiceFake() : super(Dio());

  List<Grupo> resposta = const [];
  Object? falha;

  @override
  Future<Pagina<Grupo>> listar({int page = 0, int size = 20}) async {
    if (falha != null) throw falha!;
    return Pagina(
      content: resposta,
      page: page,
      size: size,
      totalElements: resposta.length,
      totalPages: 1,
      first: true,
      last: true,
    );
  }
}

Grupo _grupo(int id, String nome, {List<UsuarioResumo> participantes = const []}) {
  return Grupo(
    id: id,
    nomeGrupo: nome,
    dono: const UsuarioResumo(id: 7, nome: 'Gabriel'),
    participantes: participantes,
  );
}

void main() {
  late AppDatabase db;
  late _GrupoServiceFake service;
  late GrupoRepository repository;

  setUp(() {
    db = AppDatabase.paraTeste(NativeDatabase.memory());
    service = _GrupoServiceFake();
    repository = GrupoRepository(service, db);
  });
  tearDown(() => db.close());

  test('cache começa vazio', () async {
    expect(await repository.lerCache(), isEmpty);
  });

  test('sincronizar grava grupos e participantes no cache', () async {
    service.resposta = [
      _grupo(
        10,
        'Viagem',
        participantes: const [
          UsuarioResumo(id: 7, nome: 'Gabriel'),
          UsuarioResumo(id: 8, nome: 'Bruna'),
        ],
      ),
    ];

    await repository.sincronizar();
    final cache = await repository.lerCache();

    expect(cache, hasLength(1));
    expect(cache.single.id, 10);
    expect(cache.single.nomeGrupo, 'Viagem');
    expect(cache.single.dono?.nome, 'Gabriel');
    expect(cache.single.participantes.map((p) => p.nome), ['Gabriel', 'Bruna']);
  });

  test('sincronizar de novo atualiza sem duplicar', () async {
    service.resposta = [_grupo(10, 'Viagem')];
    await repository.sincronizar();

    service.resposta = [_grupo(10, 'Viagem de férias')];
    await repository.sincronizar();

    final cache = await repository.lerCache();
    expect(cache, hasLength(1));
    expect(cache.single.nomeGrupo, 'Viagem de férias');
  });

  test('grupo que sumiu da API sai do cache', () async {
    service.resposta = [_grupo(10, 'Viagem'), _grupo(11, 'República')];
    await repository.sincronizar();

    service.resposta = [_grupo(10, 'Viagem')];
    await repository.sincronizar();

    final cache = await repository.lerCache();
    expect(cache.map((g) => g.id), [10]);
  });

  test('grupo pendente de envio sobrevive à sincronização', () async {
    await db
        .into(db.grupos)
        .insert(
          GruposCompanion.insert(
            nomeGrupo: 'Criado offline',
            estadoSync: EstadoSync.criacaoPendente,
          ),
        );

    service.resposta = [_grupo(10, 'Viagem')];
    await repository.sincronizar();

    final linhas = await db.select(db.grupos).get();
    expect(linhas, hasLength(2));
    expect(
      linhas.where((g) => g.estadoSync == EstadoSync.criacaoPendente),
      hasLength(1),
    );
  });

  test('cache continua legível quando a API falha', () async {
    service.resposta = [_grupo(10, 'Viagem')];
    await repository.sincronizar();

    service.falha = Exception('sem rede');

    expect(() => repository.sincronizar(), throwsA(isA<Exception>()));
    expect(await repository.lerCache(), hasLength(1));
  });

  test('lista sai ordenada por nome, ignorando maiúsculas', () async {
    service.resposta = [
      _grupo(10, 'viagem'),
      _grupo(11, 'Aluguel'),
      _grupo(12, 'Churrasco'),
    ];

    await repository.sincronizar();

    final cache = await repository.lerCache();
    expect(cache.map((g) => g.nomeGrupo), ['Aluguel', 'Churrasco', 'viagem']);
  });
}
