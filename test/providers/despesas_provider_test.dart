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
import "package:allypay_app/providers/despesas_provider.dart";
import "package:allypay_app/service/api/despesa_api.dart";
import "package:allypay_app/service/despesa_service.dart";

const _grupoRemoto = 10;
const _autor = UsuarioResumo(id: 7, nome: "Gabriel");

class _DespesaApiFake extends DespesaApi {
  _DespesaApiFake() : super(Dio());

  /// Cada item é uma página da listagem do servidor.
  List<List<Despesa>> paginas = const [[]];

  bool semRede = false;

  /// Descrições que chegaram ao servidor pelo envio de pendentes.
  final List<String> criadas = [];

  @override
  Future<Pagina<Despesa>> baixarPaginaDeDespesas(int grupoId, {int page = 0, int size = 20}) async {
    return Pagina(
      content: paginas[page],
      page: page,
      size: size,
      totalElements: paginas.fold(0, (total, pagina) => total + pagina.length),
      totalPages: paginas.length,
      first: page == 0,
      last: page == paginas.length - 1,
    );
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
    if (semRede) {
      throw const ApiException(tipo: TipoFalha.semConexao, message: "Sem conexão.");
    }
    criadas.add(descricao);
    return _despesa(100, descricao);
  }
}

Despesa _despesa(int id, String descricao) {
  return Despesa(
    id: id,
    descricao: descricao,
    valor: 30,
    data: DateTime(2026, 9, 20),
    categoria: Categoria.mercado,
    grupoId: _grupoRemoto,
    grupoNome: "Viagem",
    pagoPor: _autor,
    participantesIds: const [7, 8],
  );
}

void main() {
  late AppDatabase db;
  late _DespesaApiFake api;
  late DespesasProvider provider;

  setUp(() async {
    db = AppDatabase.paraTeste(NativeDatabase.memory());
    api = _DespesaApiFake();

    final grupoLocal = await db
        .into(db.grupos)
        .insert(
          GruposCompanion.insert(
            idRemoto: const Value(_grupoRemoto),
            usuarioId: _autor.id,
            nomeGrupo: "Viagem",
            estadoSync: EstadoSync.sincronizado,
          ),
        );

    provider = DespesasProvider(DespesaService(api, DespesaRepository(db), GrupoRepository(db)), grupoLocal, _autor);
  });
  tearDown(() => db.close());

  List<int?> idsNaTela() => provider.despesas.map((d) => d.id).toList();

  test("abrir a aba baixa só a primeira página", () async {
    api.paginas = [
      [_despesa(1, "Gasolina")],
      [_despesa(2, "Mercado")],
    ];

    await provider.carregar();

    expect(idsNaTela(), [1]);
    expect(provider.temMais, isTrue);
  });

  test("atualizar apaga a despesa que sumiu do servidor, mesmo em várias páginas", () async {
    api.paginas = [
      [_despesa(1, "Gasolina"), _despesa(2, "Mercado"), _despesa(3, "Pizza")],
    ];
    await provider.carregar();
    expect(idsNaTela(), hasLength(3));

    // A 3 foi excluída no servidor, e o que sobrou agora vem em duas páginas: é
    // aqui que o refresh de uma página só deixava passar.
    api.paginas = [
      [_despesa(1, "Gasolina")],
      [_despesa(2, "Mercado")],
    ];
    await provider.atualizar();

    expect(idsNaTela(), unorderedEquals([1, 2]));
    expect(provider.temMais, isFalse);
  });

  test("despesa lançada offline sobe antes de a lista ser baixada", () async {
    api.semRede = true;
    await provider.criar(descricao: "Churrasco", valor: 80);
    api.semRede = false;

    api.paginas = [
      [_despesa(1, "Gasolina")],
      [_despesa(100, "Churrasco")],
    ];
    await provider.atualizar();

    expect(api.criadas, ["Churrasco"]);
    // Subiu antes de baixar, então volta na listagem como uma linha só — e a
    // faxina do que sumiu não leva junto o que acabou de subir.
    expect(idsNaTela(), unorderedEquals([1, 100]));
  });
}
