import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:allypay_app/core/network/api_exception.dart';
import 'package:allypay_app/database/app_database.dart';
import 'package:allypay_app/database/repository/despesa_repository.dart';
import 'package:allypay_app/model/auth/usuario_resumo.dart';
import 'package:allypay_app/model/despesa/categoria.dart';
import 'package:allypay_app/model/despesa/despesa.dart';
import 'package:allypay_app/model/pagina.dart';
import 'package:allypay_app/model/sync/estado_sync.dart';
import 'package:allypay_app/service/despesa_service.dart';

const _grupoRemoto = 10;
const _autor = UsuarioResumo(id: 7, nome: 'Gabriel');

const _semRede = ApiException(
  tipo: TipoFalha.semConexao,
  message: 'Sem conexão com o servidor.',
);
const _valorInvalido = ApiException(
  tipo: TipoFalha.dadoInvalido,
  message: 'O valor deve ser maior que zero.',
  statusCode: 400,
);

class _DespesaServiceFake extends DespesaService {
  _DespesaServiceFake() : super(Dio());

  Object? falhaAoCriar;
  Object? falhaAoEditar;
  Object? falhaAoExcluir;
  final chavesRecebidas = <String?>[];
  final editados = <int>[];
  final excluidos = <int>[];
  List<Despesa> naListagem = const [];
  int proximoId = 100;

  @override
  Future<Pagina<Despesa>> listar(int grupoId, {int page = 0, int size = 20}) {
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
  Future<Despesa> editar(
    int grupoId,
    int despesaId, {
    required String descricao,
    required double valor,
    DateTime? data,
    Categoria? categoria,
  }) async {
    editados.add(despesaId);
    if (falhaAoEditar != null) throw falhaAoEditar!;
    return Despesa(
      id: despesaId,
      descricao: descricao,
      valor: valor,
      data: data ?? DateTime(2026, 8, 2),
      categoria: categoria,
      grupoId: grupoId,
      grupoNome: 'Viagem',
      pagoPor: _autor,
    );
  }

  @override
  Future<void> excluir(int grupoId, int despesaId) async {
    excluidos.add(despesaId);
    if (falhaAoExcluir != null) throw falhaAoExcluir!;
  }

  @override
  Future<Despesa> criar(
    int grupoId, {
    required String descricao,
    required double valor,
    DateTime? data,
    Categoria? categoria,
    String? chaveIdempotencia,
  }) async {
    chavesRecebidas.add(chaveIdempotencia);
    if (falhaAoCriar != null) throw falhaAoCriar!;
    return Despesa(
      id: proximoId++,
      descricao: descricao,
      valor: valor,
      data: data ?? DateTime(2026, 8, 2),
      categoria: categoria,
      grupoId: grupoId,
      grupoNome: 'Viagem',
      pagoPor: _autor,
    );
  }
}

void main() {
  late AppDatabase db;
  late _DespesaServiceFake service;
  late DespesaRepository repository;
  late int grupoLocal;

  setUp(() async {
    db = AppDatabase.paraTeste(NativeDatabase.memory());
    service = _DespesaServiceFake();
    repository = DespesaRepository(service, db);
    grupoLocal = await db
        .into(db.grupos)
        .insert(
          GruposCompanion.insert(
            idRemoto: const Value(_grupoRemoto),
            nomeGrupo: 'Viagem',
            estadoSync: EstadoSync.sincronizado,
          ),
        );
  });
  tearDown(() => db.close());

  Future<Despesa> lancar({double valor = 30}) {
    return repository.criar(
      grupoLocal,
      autor: _autor,
      descricao: 'Gasolina',
      valor: valor,
      data: DateTime(2026, 8, 2),
      categoria: Categoria.transporte,
    );
  }

  test('online: sobe na hora e nasce sincronizada', () async {
    final despesa = await lancar();

    expect(despesa.id, 100);
    expect(despesa.pendente, isFalse);
    expect(despesa.estadoSync, EstadoSync.sincronizado);
  });

  test('offline: fica pendente e já aparece na lista', () async {
    service.falhaAoCriar = _semRede;

    final despesa = await lancar();

    expect(despesa.id, isNull);
    expect(despesa.idLocal, isNotNull);
    expect(despesa.pendente, isTrue);
    expect(despesa.pagoPor.nome, 'Gabriel');

    final lista = await repository.lerCache(grupoLocal);
    expect(lista.map((d) => d.descricao), ['Gasolina']);
  });

  test('offline: a linha guarda a chave de idempotência', () async {
    service.falhaAoCriar = _semRede;
    await lancar();

    final linha = await db.select(db.despesas).getSingle();
    expect(linha.chaveIdempotencia, isNotNull);
    expect(linha.chaveIdempotencia, hasLength(36));
  });

  test('API recusa o conteúdo: não deixa rascunho para trás', () async {
    service.falhaAoCriar = _valorInvalido;

    await expectLater(lancar(), throwsA(isA<ApiException>()));

    expect(await db.select(db.despesas).get(), isEmpty);
  });

  test('reenvio manda a mesma chave e marca como sincronizada', () async {
    service.falhaAoCriar = _semRede;
    final pendente = await lancar();
    final chaveNoPrimeiroEnvio = service.chavesRecebidas.single;

    service.falhaAoCriar = null;
    await repository.enviarPendente(pendente.idLocal!);

    expect(service.chavesRecebidas, hasLength(2));
    expect(service.chavesRecebidas.last, chaveNoPrimeiroEnvio);

    final linha = await db.select(db.despesas).getSingle();
    expect(linha.idRemoto, 100);
    expect(linha.estadoSync, EstadoSync.sincronizado);
    expect(linha.ultimoErro, isNull);
  });

  test('enviarPendentes sobe a fila na ordem de criação', () async {
    service.falhaAoCriar = _semRede;
    await lancar(valor: 10);
    await lancar(valor: 20);

    service.falhaAoCriar = null;
    await repository.enviarPendentes(grupoLocal);

    final linhas = await db.select(db.despesas).get()
      ..sort((a, b) => a.idLocal.compareTo(b.idLocal));
    expect(linhas.map((d) => d.idRemoto), [100, 101]);
    expect(linhas.every((d) => d.estadoSync == EstadoSync.sincronizado), true);
  });

  test('falha no envio conta a tentativa e guarda o motivo', () async {
    service.falhaAoCriar = _semRede;
    final pendente = await lancar();

    await expectLater(
      repository.enviarPendente(pendente.idLocal!),
      throwsA(isA<ApiException>()),
    );

    final linha = await db.select(db.despesas).getSingle();
    expect(linha.tentativas, 2);
    expect(linha.ultimoErro, 'Sem conexão com o servidor.');
    expect(linha.estadoSync, EstadoSync.criacaoPendente);
  });

  test('sincronizar não apaga a despesa que ainda não subiu', () async {
    service.falhaAoCriar = _semRede;
    await lancar();

    service.falhaAoCriar = null;
    await repository.sincronizar(grupoLocal);

    expect(await db.select(db.despesas).get(), hasLength(1));
  });

  group('editar', () {
    test('offline: guarda o valor novo como edição pendente', () async {
      final despesa = await lancar(); // sobe: fica sincronizada
      service.falhaAoEditar = _semRede;

      final editada = await repository.editar(
        despesa.idLocal!,
        descricao: 'Gasolina (ida e volta)',
        valor: 45,
      );

      expect(editada.descricao, 'Gasolina (ida e volta)');
      expect(editada.valor, 45);
      expect(editada.estadoSync, EstadoSync.edicaoPendente);
      expect(editada.id, 100, reason: 'continua apontando para o servidor');
    });

    test('editar o que nunca subiu continua sendo criação', () async {
      service.falhaAoCriar = _semRede;
      final pendente = await lancar();

      final editada = await repository.editar(
        pendente.idLocal!,
        descricao: 'Outro nome',
        valor: 99,
      );

      expect(editada.estadoSync, EstadoSync.criacaoPendente);
      expect(editada.id, isNull);
    });

    test('a edição pendente sobe como PUT no reenvio', () async {
      final despesa = await lancar();
      service.falhaAoEditar = _semRede;
      await repository.editar(
        despesa.idLocal!,
        descricao: 'Corrigida',
        valor: 45,
      );

      service.falhaAoEditar = null;
      await repository.enviarPendente(despesa.idLocal!);

      expect(service.editados, [100, 100]);
      final linha = await db.select(db.despesas).getSingle();
      expect(linha.estadoSync, EstadoSync.sincronizado);
    });
  });

  group('excluir', () {
    test('o que nunca subiu morre no aparelho, sem DELETE', () async {
      service.falhaAoCriar = _semRede;
      final pendente = await lancar();

      await repository.excluir(pendente.idLocal!);

      expect(await db.select(db.despesas).get(), isEmpty);
      expect(service.excluidos, isEmpty);
    });

    test('offline: some da lista e fica marcada para exclusão', () async {
      final despesa = await lancar();
      service.falhaAoExcluir = _semRede;

      await repository.excluir(despesa.idLocal!);

      expect(await repository.lerCache(grupoLocal), isEmpty);
      final linha = await db.select(db.despesas).getSingle();
      expect(linha.estadoSync, EstadoSync.exclusaoPendente);
    });

    test('o DELETE pendente sobe e aí sim a linha some', () async {
      final despesa = await lancar();
      service.falhaAoExcluir = _semRede;
      await repository.excluir(despesa.idLocal!);

      service.falhaAoExcluir = null;
      await repository.enviarPendente(despesa.idLocal!);

      expect(service.excluidos, [100, 100]);
      expect(await db.select(db.despesas).get(), isEmpty);
    });

    test('404 no DELETE é sucesso: já não existia lá', () async {
      final despesa = await lancar();
      service.falhaAoExcluir = _semRede;
      await repository.excluir(despesa.idLocal!);

      service.falhaAoExcluir = const ApiException(
        tipo: TipoFalha.naoEncontrado,
        message: 'Despesa não encontrada.',
        statusCode: 404,
      );
      await repository.enviarPendente(despesa.idLocal!);

      expect(await db.select(db.despesas).get(), isEmpty);
    });
  });

  test('o servidor não sobrescreve a edição que ainda não subiu', () async {
    final despesa = await lancar();
    service.falhaAoEditar = _semRede;
    await repository.editar(
      despesa.idLocal!,
      descricao: 'Valor que eu corrigi',
      valor: 45,
    );

    // A listagem traz a versão antiga, que ainda é o que existe no servidor.
    service.naListagem = [
      Despesa(
        id: 100,
        descricao: 'Gasolina',
        valor: 30,
        data: DateTime(2026, 8, 2),
        categoria: Categoria.transporte,
        grupoId: _grupoRemoto,
        grupoNome: 'Viagem',
        pagoPor: _autor,
      ),
    ];
    await repository.sincronizar(grupoLocal);

    final linha = await db.select(db.despesas).getSingle();
    expect(linha.descricao, 'Valor que eu corrigi');
    expect(linha.valor, 45);
    expect(linha.estadoSync, EstadoSync.edicaoPendente);
  });
}
