import "package:dio/dio.dart";
import "package:drift/native.dart";
import "package:flutter_test/flutter_test.dart";

import "package:allypay_app/core/network/api_exception.dart";
import "package:allypay_app/database/app_database.dart";
import "package:allypay_app/database/repository/despesa_repository.dart";
import "package:allypay_app/database/repository/grupo_repository.dart";
import "package:allypay_app/database/repository/pagamento_repository.dart";
import "package:allypay_app/model/auth/usuario_resumo.dart";
import "package:allypay_app/model/grupo/grupo.dart";
import "package:allypay_app/model/pagina.dart";
import "package:allypay_app/providers/grupos_provider.dart";
import "package:allypay_app/service/api/despesa_api.dart";
import "package:allypay_app/service/api/grupo_api.dart";
import "package:allypay_app/service/api/pagamento_api.dart";
import "package:allypay_app/service/despesa_service.dart";
import "package:allypay_app/service/grupo_service.dart";
import "package:allypay_app/service/pagamento_service.dart";
import "package:allypay_app/service/resumo_service.dart";

const _dono = UsuarioResumo(id: 7, nome: "Gabriel");

class _GrupoApiFake extends GrupoApi {
  _GrupoApiFake() : super(Dio());

  /// Cada item é uma página da listagem do servidor.
  List<List<Grupo>> paginas = const [[]];

  bool semRede = false;

  /// Nomes que chegaram ao servidor pelo envio de pendentes.
  final List<String> criados = [];

  @override
  Future<Grupo> enviarCriacaoDeGrupo(String nomeGrupo, {String? chaveIdempotencia}) async {
    if (semRede) {
      throw const ApiException(tipo: TipoFalha.semConexao, message: "Sem conexão.");
    }
    criados.add(nomeGrupo);
    return _grupo(100, nomeGrupo);
  }

  @override
  Future<Pagina<Grupo>> baixarPaginaDeGrupos({int page = 0, int size = 20}) async {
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
}

Grupo _grupo(int id, String nome) => Grupo(id: id, nomeGrupo: nome, dono: _dono, participantes: const [_dono]);

void main() {
  late AppDatabase db;
  late _GrupoApiFake api;
  late GruposProvider provider;

  setUp(() {
    db = AppDatabase.paraTeste(NativeDatabase.memory());
    api = _GrupoApiFake();

    final gruposRepository = GrupoRepository(db);
    final grupoService = GrupoService(api, gruposRepository);
    // Despesa e acerto entram só pelo saldo do card, que lê o banco: a API
    // deles não chega a ser chamada.
    final despesaService = DespesaService(DespesaApi(Dio()), DespesaRepository(db), gruposRepository);
    final pagamentoService = PagamentoService(PagamentoApi(Dio()), PagamentoRepository(db), gruposRepository);

    provider = GruposProvider(grupoService, ResumoService(grupoService, despesaService, pagamentoService), _dono);
  });
  tearDown(() => db.close());

  List<int?> idsNaTela() => provider.grupos.map((g) => g.id).toList();

  test("abrir a tela baixa só a primeira página", () async {
    api.paginas = [
      [_grupo(1, "Apê")],
      [_grupo(2, "Viagem")],
    ];

    await provider.carregar();

    expect(idsNaTela(), [1]);
    expect(provider.temMais, isTrue);
  });

  test("atualizar apaga o grupo que sumiu do servidor, mesmo em várias páginas", () async {
    api.paginas = [
      [_grupo(1, "Apê"), _grupo(2, "Viagem"), _grupo(3, "República")],
    ];
    await provider.carregar();
    expect(idsNaTela(), hasLength(3));

    // O grupo 3 foi excluído no servidor, e o que sobrou agora vem em duas
    // páginas: é aqui que o refresh de uma página só deixava passar.
    api.paginas = [
      [_grupo(1, "Apê")],
      [_grupo(2, "Viagem")],
    ];
    await provider.atualizar();

    expect(idsNaTela(), unorderedEquals([1, 2]));
    expect(provider.temMais, isFalse);
  });

  test("grupo criado offline sobe antes de a lista ser baixada", () async {
    api.semRede = true;
    await provider.criar("Churrasco");
    api.semRede = false;

    api.paginas = [
      [_grupo(1, "Apê")],
      [_grupo(100, "Churrasco")],
    ];
    await provider.atualizar();

    expect(api.criados, ["Churrasco"]);
    // Subiu antes de baixar, então volta na listagem como uma linha só — e a
    // faxina do que sumiu não leva junto o que acabou de subir.
    expect(idsNaTela(), unorderedEquals([1, 100]));
  });
}
