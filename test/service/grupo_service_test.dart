import "package:dio/dio.dart";
import "package:drift/drift.dart" show Value;
import "package:drift/native.dart";
import "package:flutter_test/flutter_test.dart";

import "package:allypay_app/database/app_database.dart";
import "package:allypay_app/database/repository/grupo_repository.dart";
import "package:allypay_app/model/auth/usuario_resumo.dart";
import "package:allypay_app/model/grupo/grupo.dart";
import "package:allypay_app/model/pagina.dart";
import "package:allypay_app/model/sync/estado_sync.dart";
import "package:allypay_app/service/grupo_service.dart";
import "package:allypay_app/service/api/grupo_api.dart";

/// Quem está logado no aparelho: o cache é por conta.
const _usuarioLogado = 7;

class _GrupoApiFake extends GrupoApi {
  _GrupoApiFake() : super(Dio());

  List<Grupo> resposta = const [];
  Object? falha;

  /// Quando preenchido, cada item é uma página e `resposta` é ignorada.
  List<List<Grupo>>? paginas;

  @override
  Future<Pagina<Grupo>> baixarPaginaDeGrupos({int page = 0, int size = 20}) async {
    if (falha != null) {
      throw falha!;
    }

    final todas = paginas ?? [resposta];
    return Pagina(
      content: todas[page],
      page: page,
      size: size,
      totalElements: todas.fold(0, (total, pagina) => total + pagina.length),
      totalPages: todas.length,
      first: page == 0,
      last: page == todas.length - 1,
    );
  }
}

Grupo _grupo(int id, String nome, {List<UsuarioResumo> participantes = const []}) {
  return Grupo(
    id: id,
    nomeGrupo: nome,
    dono: const UsuarioResumo(id: 7, nome: "Gabriel"),
    participantes: participantes,
  );
}

void main() {
  late AppDatabase db;
  late _GrupoApiFake api;
  late GrupoService service;

  setUp(() {
    db = AppDatabase.paraTeste(NativeDatabase.memory());
    api = _GrupoApiFake();
    service = GrupoService(api, GrupoRepository(db));
  });
  tearDown(() => db.close());

  test("cache começa vazio", () async {
    expect(await service.lerCache(_usuarioLogado), isEmpty);
  });

  test("sincronizar grava grupos e participantes no cache", () async {
    api.resposta = [
      _grupo(
        10,
        "Viagem",
        participantes: const [
          UsuarioResumo(id: 7, nome: "Gabriel"),
          UsuarioResumo(id: 8, nome: "Bruna"),
        ],
      ),
    ];

    await service.sincronizar(_usuarioLogado);
    final cache = await service.lerCache(_usuarioLogado);

    expect(cache, hasLength(1));
    expect(cache.single.id, 10);
    expect(cache.single.nomeGrupo, "Viagem");
    expect(cache.single.dono?.nome, "Gabriel");
    expect(cache.single.participantes.map((p) => p.nome), ["Gabriel", "Bruna"]);
    expect(cache.single.participantes.every((p) => p.ativo), isTrue);
  });

  test("participante de conta excluída continua no grupo, marcado como inativo", () async {
    api.resposta = [
      _grupo(
        10,
        "Viagem",
        participantes: const [
          UsuarioResumo(id: 7, nome: "Gabriel"),
          UsuarioResumo(id: 8, nome: "Usuário excluído", ativo: false),
        ],
      ),
    ];

    await service.sincronizar(_usuarioLogado);

    // Some da divisão de despesa nova, mas fica na lista: é o nome que as
    // despesas antigas dele precisam para aparecer.
    final grupo = (await service.lerCache(_usuarioLogado)).single;
    expect(grupo.participantes.map((p) => p.nome), ["Gabriel", "Usuário excluído"]);
    expect(grupo.participantes.firstWhere((p) => p.id == 8).ativo, isFalse);
    expect(await GrupoRepository(db).buscarIdsDosParticipantesDoGrupo(grupo.idLocal!), [7]);
  });

  test("sincronizar de novo atualiza sem duplicar", () async {
    api.resposta = [_grupo(10, "Viagem")];
    await service.sincronizar(_usuarioLogado);

    api.resposta = [_grupo(10, "Viagem de férias")];
    await service.sincronizar(_usuarioLogado);

    final cache = await service.lerCache(_usuarioLogado);
    expect(cache, hasLength(1));
    expect(cache.single.nomeGrupo, "Viagem de férias");
  });

  test("grupo que sumiu da API sai do cache", () async {
    api.resposta = [_grupo(10, "Viagem"), _grupo(11, "República")];
    await service.sincronizar(_usuarioLogado);

    api.resposta = [_grupo(10, "Viagem")];
    await service.sincronizar(_usuarioLogado);

    final cache = await service.lerCache(_usuarioLogado);
    expect(cache.map((g) => g.id), [10]);
  });

  test("grupo pendente de envio sobrevive à sincronização", () async {
    await db
        .into(db.grupos)
        .insert(
          GruposCompanion.insert(
            usuarioId: const Value(_usuarioLogado),
            nomeGrupo: "Criado offline",
            estadoSync: EstadoSync.criacaoPendente,
          ),
        );

    api.resposta = [_grupo(10, "Viagem")];
    await service.sincronizar(_usuarioLogado);

    final linhas = await db.select(db.grupos).get();
    expect(linhas, hasLength(2));
    expect(linhas.where((g) => g.estadoSync == EstadoSync.criacaoPendente), hasLength(1));
  });

  test("cache continua legível quando a API falha", () async {
    api.resposta = [_grupo(10, "Viagem")];
    await service.sincronizar(_usuarioLogado);

    api.falha = Exception("sem rede");

    expect(() => service.sincronizar(_usuarioLogado), throwsA(isA<Exception>()));
    expect(await service.lerCache(_usuarioLogado), hasLength(1));
  });

  test("lista sai ordenada por nome, ignorando maiúsculas", () async {
    api.resposta = [_grupo(10, "viagem"), _grupo(11, "Aluguel"), _grupo(12, "Churrasco")];

    await service.sincronizar(_usuarioLogado);

    final cache = await service.lerCache(_usuarioLogado);
    expect(cache.map((g) => g.nomeGrupo), ["Aluguel", "Churrasco", "viagem"]);
  });

  group("cache por conta", () {
    const daBruna = 8;

    test("cada conta enxerga só os seus grupos", () async {
      api.resposta = [_grupo(10, "Viagem")];
      await service.sincronizar(_usuarioLogado);

      api.resposta = [_grupo(20, "República")];
      await service.sincronizar(daBruna);

      expect((await service.lerCache(_usuarioLogado)).map((g) => g.id), [10]);
      expect((await service.lerCache(daBruna)).map((g) => g.id), [20]);
      // As duas cópias convivem no mesmo banco.
      expect(await db.select(db.grupos).get(), hasLength(2));
    });

    test("o mesmo grupo do servidor vira uma cópia para cada conta", () async {
      api.resposta = [_grupo(10, "Viagem")];
      await service.sincronizar(_usuarioLogado);
      await service.sincronizar(daBruna);

      final copias = await db.select(db.grupos).get();
      expect(copias, hasLength(2));
      expect(copias.map((g) => g.usuarioId), unorderedEquals([_usuarioLogado, daBruna]));
      expect(copias.map((g) => g.idRemoto), [10, 10]);
    });

    test("sincronizar de uma conta não apaga o grupo da outra", () async {
      api.resposta = [_grupo(10, "Viagem")];
      await service.sincronizar(_usuarioLogado);

      // A Bruna não participa do grupo 10: a lista dela vem sem ele.
      api.resposta = [_grupo(20, "República")];
      await service.sincronizarTudo(daBruna);

      expect((await service.lerCache(_usuarioLogado)).map((g) => g.id), [10]);
    });

    test("a fila de uma conta não sobe pela outra", () async {
      await db
          .into(db.grupos)
          .insert(
            GruposCompanion.insert(
              usuarioId: const Value(_usuarioLogado),
              nomeGrupo: "Criado offline",
              estadoSync: EstadoSync.criacaoPendente,
            ),
          );

      await service.enviarPendentes(daBruna);

      // Continua pendente: quem entrou depois não manda o que não é dele.
      final linha = await (db.select(db.grupos)..where((g) => g.idRemoto.isNull())).getSingle();
      expect(linha.estadoSync, EstadoSync.criacaoPendente);
    });
  });

  group("lista em várias páginas", () {
    test("sincronizar só a primeira página não apaga os grupos das outras, nem o que está dentro deles", () async {
      api.resposta = [_grupo(10, "Viagem"), _grupo(11, "República")];
      await service.sincronizar(_usuarioLogado);
      final republica = (await service.lerCache(_usuarioLogado)).firstWhere((g) => g.id == 11).idLocal!;
      await db
          .into(db.despesas)
          .insert(
            DespesasCompanion.insert(
              grupoLocal: republica,
              descricao: "Lançada offline",
              valor: 10,
              data: DateTime(2026, 8, 3),
              pagoPorId: 7,
              pagoPorNome: "Gabriel",
              estadoSync: EstadoSync.criacaoPendente,
            ),
          );

      api.paginas = [
        [_grupo(10, "Viagem")],
        [_grupo(11, "República")],
      ];
      await service.sincronizar(_usuarioLogado);

      expect((await service.lerCache(_usuarioLogado)).map((g) => g.id), unorderedEquals([10, 11]));
      expect(await db.select(db.despesas).get(), hasLength(1));
    });

    test("sincronizarTudo apaga o grupo que sumiu só depois da última página", () async {
      api.resposta = [_grupo(10, "Viagem"), _grupo(11, "República"), _grupo(12, "Churrasco")];
      await service.sincronizar(_usuarioLogado);

      api.paginas = [
        [_grupo(10, "Viagem")],
        [_grupo(11, "República")],
      ];
      await service.sincronizarTudo(_usuarioLogado);

      expect((await service.lerCache(_usuarioLogado)).map((g) => g.id), unorderedEquals([10, 11]));
    });
  });
}
