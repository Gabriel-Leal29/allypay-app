import "package:dio/dio.dart";
import "package:drift/drift.dart" show Value;
import "package:drift/native.dart";
import "package:flutter_test/flutter_test.dart";

import "package:allypay_app/core/network/api_exception.dart";
import "package:allypay_app/database/app_database.dart";
import "package:allypay_app/database/repository/despesa_repository.dart";
import "package:allypay_app/database/repository/grupo_repository.dart";
import "package:allypay_app/model/auth/usuario_resumo.dart";
import "package:allypay_app/model/despesa/categoria.dart";
import "package:allypay_app/model/despesa/despesa.dart";
import "package:allypay_app/model/pagina.dart";
import "package:allypay_app/model/sync/estado_sync.dart";
import "package:allypay_app/service/api/despesa_api.dart";
import "package:allypay_app/service/despesa_service.dart";

const _grupoRemoto = 10;
const _autor = UsuarioResumo(id: 7, nome: "Gabriel");

const _semRede = ApiException(tipo: TipoFalha.semConexao, message: "Sem conexão com o servidor.");
const _valorInvalido = ApiException(
  tipo: TipoFalha.dadoInvalido,
  message: "O valor deve ser maior que zero.",
  statusCode: 400,
);

class _DespesaApiFake extends DespesaApi {
  _DespesaApiFake() : super(Dio());

  Object? falhaAoCriar;
  Object? falhaAoEditar;
  Object? falhaAoExcluir;
  final chavesRecebidas = <String?>[];
  final editados = <int>[];
  final excluidos = <int>[];
  List<Despesa> naListagem = const [];
  int proximoId = 100;

  /// A foto que o servidor tira no POST — pode divergir do palpite local.
  List<int> participantesDoServidor = const [7];

  @override
  Future<Pagina<Despesa>> baixarPaginaDeDespesas(int grupoId, {int page = 0, int size = 20}) {
    return Future.value(
      Pagina(
        content: naListagem,
        page: 0,
        size: 20,
        totalElements: naListagem.length,
        totalPages: 1,
        first: true,
        last: true,
      ),
    );
  }

  @override
  Future<Despesa> enviarEdicaoDeDespesa(
    int grupoId,
    int despesaId, {
    required String descricao,
    required double valor,
    DateTime? data,
    Categoria? categoria,
  }) async {
    editados.add(despesaId);
    if (falhaAoEditar != null) {
      throw falhaAoEditar!;
    }
    return Despesa(
      id: despesaId,
      descricao: descricao,
      valor: valor,
      data: data ?? DateTime(2026, 8, 2),
      categoria: categoria,
      grupoId: grupoId,
      grupoNome: "Viagem",
      pagoPor: _autor,
      participantesIds: const [7],
    );
  }

  @override
  Future<void> enviarExclusaoDeDespesa(int grupoId, int despesaId) async {
    excluidos.add(despesaId);
    if (falhaAoExcluir != null) {
      throw falhaAoExcluir!;
    }
  }

  @override
  Future<Despesa> enviarCriacaoDeDespesa(
    int grupoId, {
    required String descricao,
    required double valor,
    DateTime? data,
    Categoria? categoria,
    String? chaveIdempotencia,
  }) async {
    chavesRecebidas.add(chaveIdempotencia);
    if (falhaAoCriar != null) {
      throw falhaAoCriar!;
    }
    return Despesa(
      id: proximoId++,
      descricao: descricao,
      valor: valor,
      data: data ?? DateTime(2026, 8, 2),
      categoria: categoria,
      grupoId: grupoId,
      grupoNome: "Viagem",
      pagoPor: _autor,
      participantesIds: participantesDoServidor,
    );
  }
}

void main() {
  late AppDatabase db;
  late _DespesaApiFake api;
  late DespesaService service;
  late int grupoLocal;

  setUp(() async {
    db = AppDatabase.paraTeste(NativeDatabase.memory());
    api = _DespesaApiFake();
    service = DespesaService(api, DespesaRepository(db), GrupoRepository(db));
    grupoLocal = await db
        .into(db.grupos)
        .insert(
          GruposCompanion.insert(
            idRemoto: const Value(_grupoRemoto),
            usuarioId: _autor.id,
            nomeGrupo: "Viagem",
            estadoSync: EstadoSync.sincronizado,
          ),
        );
  });
  tearDown(() => db.close());

  Future<Despesa> lancar({double valor = 30}) {
    return service.criar(
      grupoLocal,
      autor: _autor,
      descricao: "Gasolina",
      valor: valor,
      data: DateTime(2026, 8, 2),
      categoria: Categoria.transporte,
    );
  }

  test("online: sobe na hora e nasce sincronizada", () async {
    final despesa = await lancar();

    expect(despesa.id, 100);
    expect(despesa.pendente, isFalse);
    expect(despesa.estadoSync, EstadoSync.sincronizado);
  });

  test("offline: fica pendente e já aparece na lista", () async {
    api.falhaAoCriar = _semRede;

    final despesa = await lancar();

    expect(despesa.id, isNull);
    expect(despesa.idLocal, isNotNull);
    expect(despesa.pendente, isTrue);
    expect(despesa.pagoPor.nome, "Gabriel");

    final lista = await service.lerCache(grupoLocal);
    expect(lista.map((d) => d.descricao), ["Gasolina"]);
  });

  test("offline: a linha guarda a chave de idempotência", () async {
    api.falhaAoCriar = _semRede;
    await lancar();

    final linha = await db.select(db.despesas).getSingle();
    expect(linha.chaveIdempotencia, isNotNull);
    expect(linha.chaveIdempotencia, hasLength(36));
  });

  Future<void> colocarNoGrupo(List<int> usuariosIds, {List<int> excluidos = const []}) {
    return db.batch((batch) {
      batch.insertAll(db.participantes, [
        for (final id in usuariosIds)
          ParticipantesCompanion.insert(grupoLocal: grupoLocal, usuarioId: id, nome: "Membro $id"),
        for (final id in excluidos)
          ParticipantesCompanion.insert(
            grupoLocal: grupoLocal,
            usuarioId: id,
            nome: "Usuário excluído",
            ativo: const Value(false),
          ),
      ]);
    });
  }

  test("offline: quem divide é quem está no grupo agora", () async {
    await colocarNoGrupo([7, 8, 9]);
    api.falhaAoCriar = _semRede;

    final despesa = await lancar();

    expect(despesa.participantesIds, unorderedEquals([7, 8, 9]));
    // Gravou de verdade: é desse cache que o saldo offline vai ler.
    expect((await service.lerCache(grupoLocal)).single.participantesIds, unorderedEquals([7, 8, 9]));
  });

  test("offline: conta excluída não entra na divisão da despesa nova", () async {
    await colocarNoGrupo([7, 8], excluidos: [9]);
    api.falhaAoCriar = _semRede;

    final despesa = await lancar();

    // Mesmo palpite que o servidor faria: o 9 fica só nas despesas antigas.
    expect(despesa.participantesIds, unorderedEquals([7, 8]));
  });

  test("offline: quem paga divide mesmo fora do cache do grupo", () async {
    await colocarNoGrupo([8, 9]);
    api.falhaAoCriar = _semRede;

    final despesa = await lancar();

    expect(despesa.participantesIds, unorderedEquals([7, 8, 9]));
  });

  test("ao subir, adota quem divide segundo o servidor", () async {
    // O cache ainda não sabe do 9, que entrou no grupo pelo servidor.
    await colocarNoGrupo([7, 8]);
    api.participantesDoServidor = const [7, 8, 9];

    final despesa = await lancar();

    expect(despesa.participantesIds, unorderedEquals([7, 8, 9]));
    expect((await service.lerCache(grupoLocal)).single.participantesIds, unorderedEquals([7, 8, 9]));
  });

  test("API recusa o conteúdo: não deixa rascunho para trás", () async {
    api.falhaAoCriar = _valorInvalido;

    await expectLater(lancar(), throwsA(isA<ApiException>()));

    expect(await db.select(db.despesas).get(), isEmpty);
  });

  test("reenvio manda a mesma chave e marca como sincronizada", () async {
    api.falhaAoCriar = _semRede;
    final pendente = await lancar();
    final chaveNoPrimeiroEnvio = api.chavesRecebidas.single;

    api.falhaAoCriar = null;
    await service.enviarPendentePorId(pendente.idLocal!);

    expect(api.chavesRecebidas, hasLength(2));
    expect(api.chavesRecebidas.last, chaveNoPrimeiroEnvio);

    final linha = await db.select(db.despesas).getSingle();
    expect(linha.idRemoto, 100);
    expect(linha.estadoSync, EstadoSync.sincronizado);
  });

  test("enviarPendentes sobe a fila na ordem de criação", () async {
    api.falhaAoCriar = _semRede;
    await lancar(valor: 10);
    await lancar(valor: 20);

    api.falhaAoCriar = null;
    await service.enviarPendentes(grupoLocal);

    final linhas = await db.select(db.despesas).get()
      ..sort((a, b) => a.idLocal.compareTo(b.idLocal));
    expect(linhas.map((d) => d.idRemoto), [100, 101]);
    expect(linhas.every((d) => d.estadoSync == EstadoSync.sincronizado), true);
  });

  test("falha no envio sobe o erro e mantém a despesa pendente", () async {
    api.falhaAoCriar = _semRede;
    final pendente = await lancar();

    await expectLater(service.enviarPendentePorId(pendente.idLocal!), throwsA(isA<ApiException>()));

    final linha = await db.select(db.despesas).getSingle();
    expect(linha.estadoSync, EstadoSync.criacaoPendente);
  });

  test("sincronizar não apaga a despesa que ainda não subiu", () async {
    api.falhaAoCriar = _semRede;
    await lancar();

    api.falhaAoCriar = null;
    await service.sincronizar(grupoLocal);

    expect(await db.select(db.despesas).get(), hasLength(1));
  });

  group("editar", () {
    test("offline: guarda o valor novo como edição pendente", () async {
      final despesa = await lancar(); // sobe: fica sincronizada
      api.falhaAoEditar = _semRede;

      final editada = await service.editar(despesa.idLocal!, descricao: "Gasolina (ida e volta)", valor: 45);

      expect(editada.descricao, "Gasolina (ida e volta)");
      expect(editada.valor, 45);
      expect(editada.estadoSync, EstadoSync.edicaoPendente);
      expect(editada.id, 100, reason: "continua apontando para o servidor");
    });

    test("editar o que nunca subiu continua sendo criação", () async {
      api.falhaAoCriar = _semRede;
      final pendente = await lancar();

      final editada = await service.editar(pendente.idLocal!, descricao: "Outro nome", valor: 99);

      expect(editada.estadoSync, EstadoSync.criacaoPendente);
      expect(editada.id, isNull);
    });

    test("a edição pendente sobe como PUT no reenvio", () async {
      final despesa = await lancar();
      api.falhaAoEditar = _semRede;
      await service.editar(despesa.idLocal!, descricao: "Corrigida", valor: 45);

      api.falhaAoEditar = null;
      await service.enviarPendentePorId(despesa.idLocal!);

      expect(api.editados, [100, 100]);
      final linha = await db.select(db.despesas).getSingle();
      expect(linha.estadoSync, EstadoSync.sincronizado);
    });
  });

  group("excluir", () {
    test("o que nunca subiu morre no aparelho, sem DELETE", () async {
      api.falhaAoCriar = _semRede;
      final pendente = await lancar();

      await service.excluir(pendente.idLocal!);

      expect(await db.select(db.despesas).get(), isEmpty);
      expect(api.excluidos, isEmpty);
    });

    test("offline: some da lista e fica marcada para exclusão", () async {
      final despesa = await lancar();
      api.falhaAoExcluir = _semRede;

      await service.excluir(despesa.idLocal!);

      expect(await service.lerCache(grupoLocal), isEmpty);
      final linha = await db.select(db.despesas).getSingle();
      expect(linha.estadoSync, EstadoSync.exclusaoPendente);
    });

    test("o DELETE pendente sobe e aí sim a linha some", () async {
      final despesa = await lancar();
      api.falhaAoExcluir = _semRede;
      await service.excluir(despesa.idLocal!);

      api.falhaAoExcluir = null;
      await service.enviarPendentePorId(despesa.idLocal!);

      expect(api.excluidos, [100, 100]);
      expect(await db.select(db.despesas).get(), isEmpty);
    });

    test("404 no DELETE é sucesso: já não existia lá", () async {
      final despesa = await lancar();
      api.falhaAoExcluir = _semRede;
      await service.excluir(despesa.idLocal!);

      api.falhaAoExcluir = const ApiException(
        tipo: TipoFalha.naoEncontrado,
        message: "Despesa não encontrada.",
        statusCode: 404,
      );
      await service.enviarPendentePorId(despesa.idLocal!);

      expect(await db.select(db.despesas).get(), isEmpty);
    });
  });

  test("o servidor não sobrescreve a edição que ainda não subiu", () async {
    final despesa = await lancar();
    api.falhaAoEditar = _semRede;
    await service.editar(despesa.idLocal!, descricao: "Valor que eu corrigi", valor: 45);

    // A listagem traz a versão antiga, que ainda é o que existe no servidor.
    api.naListagem = [
      Despesa(
        id: 100,
        descricao: "Gasolina",
        valor: 30,
        data: DateTime(2026, 8, 2),
        categoria: Categoria.transporte,
        grupoId: _grupoRemoto,
        grupoNome: "Viagem",
        pagoPor: _autor,
        participantesIds: const [7],
      ),
    ];
    await service.sincronizar(grupoLocal);

    final linha = await db.select(db.despesas).getSingle();
    expect(linha.descricao, "Valor que eu corrigi");
    expect(linha.valor, 45);
    expect(linha.estadoSync, EstadoSync.edicaoPendente);
  });
}
