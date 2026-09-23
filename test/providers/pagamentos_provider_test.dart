import "package:dio/dio.dart";
import "package:drift/drift.dart" show Value;
import "package:drift/native.dart";
import "package:flutter_test/flutter_test.dart";

import "package:allypay_app/core/network/api_exception.dart";
import "package:allypay_app/database/app_database.dart";
import "package:allypay_app/database/repository/grupo_repository.dart";
import "package:allypay_app/database/repository/pagamento_repository.dart";
import "package:allypay_app/model/auth/usuario_resumo.dart";
import "package:allypay_app/model/pagamento/pagamento.dart";
import "package:allypay_app/model/pagamento/status_pagamento.dart";
import "package:allypay_app/model/pagina.dart";
import "package:allypay_app/model/sync/estado_sync.dart";
import "package:allypay_app/providers/pagamentos_provider.dart";
import "package:allypay_app/service/api/pagamento_api.dart";
import "package:allypay_app/service/pagamento_service.dart";

const _grupoRemoto = 10;
const _gabriel = UsuarioResumo(id: 7, nome: "Gabriel");
const _bruna = UsuarioResumo(id: 8, nome: "Bruna");

class _PagamentoApiFake extends PagamentoApi {
  _PagamentoApiFake() : super(Dio());

  /// Cada item é uma página da listagem do servidor.
  List<List<Pagamento>> paginas = const [[]];

  bool semRede = false;

  /// Valores que chegaram ao servidor pelo envio de pendentes.
  final List<double> registrados = [];

  @override
  Future<Pagina<Pagamento>> baixarPaginaDePagamentos(int grupoId, {int page = 0, int size = 20}) async {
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
  Future<Pagamento> enviarCriacaoDePagamento(
    int grupoId, {
    required int recebedorId,
    required double valor,
    DateTime? data,
    String? chaveIdempotencia,
  }) async {
    if (semRede) {
      throw const ApiException(tipo: TipoFalha.semConexao, message: "Sem conexão.");
    }
    registrados.add(valor);
    return _acertoDoGabriel(100, valor: valor);
  }

  @override
  Future<Pagamento> enviarRejeicaoDePagamento(int grupoId, int pagamentoId) async {
    final noServidor = paginas.expand((pagina) => pagina);
    return noServidor.firstWhere((p) => p.id == pagamentoId).copyWith(status: StatusPagamento.rejeitado);
  }
}

/// A Bruna pagou o Gabriel: quem decide é ele, que está logado no aparelho.
Pagamento _acerto(int id, StatusPagamento status) {
  return Pagamento(
    id: id,
    valor: 20,
    data: DateTime(2026, 9, 20),
    grupoId: _grupoRemoto,
    grupoNome: "Viagem",
    pagador: _bruna,
    recebedor: _gabriel,
    status: status,
  );
}

/// O contrário: o acerto que o usuário do aparelho registra e manda para a
/// Bruna confirmar.
Pagamento _acertoDoGabriel(int id, {double valor = 50}) {
  return Pagamento(
    id: id,
    valor: valor,
    data: DateTime(2026, 9, 20),
    grupoId: _grupoRemoto,
    grupoNome: "Viagem",
    pagador: _gabriel,
    recebedor: _bruna,
  );
}

void main() {
  late AppDatabase db;
  late _PagamentoApiFake api;
  late PagamentosProvider provider;

  setUp(() async {
    db = AppDatabase.paraTeste(NativeDatabase.memory());
    api = _PagamentoApiFake();

    final grupoLocal = await db
        .into(db.grupos)
        .insert(
          GruposCompanion.insert(
            idRemoto: const Value(_grupoRemoto),
            usuarioId: _gabriel.id,
            nomeGrupo: "Viagem",
            estadoSync: EstadoSync.sincronizado,
          ),
        );

    provider = PagamentosProvider(
      PagamentoService(api, PagamentoRepository(db), GrupoRepository(db)),
      grupoLocal,
      _gabriel,
    );
  });
  tearDown(() => db.close());

  group("aviso de acertos fora do saldo", () {
    test("conta só o que espera confirmação", () async {
      api.paginas = [
        [
          _acerto(1, StatusPagamento.aguardandoConfirmacao),
          _acerto(2, StatusPagamento.confirmado),
          _acerto(3, StatusPagamento.rejeitado),
        ],
      ];

      await provider.carregar();

      // O confirmado já entrou no saldo e o rejeitado nunca vai entrar: nenhum
      // dos dois está esperando nada.
      expect(provider.naoContabilizados, 1);
    });

    test("rejeitar tira o acerto do aviso na hora", () async {
      api.paginas = [
        [_acerto(1, StatusPagamento.aguardandoConfirmacao), _acerto(2, StatusPagamento.aguardandoConfirmacao)],
      ];
      await provider.carregar();
      expect(provider.naoContabilizados, 2);

      await provider.rejeitarPagamento(provider.pagamentos.firstWhere((p) => p.id == 2));

      expect(provider.naoContabilizados, 1);
    });
  });

  group("puxar para atualizar", () {
    List<int?> idsNaTela() => provider.pagamentos.map((p) => p.id).toList();

    test("abrir a aba baixa só a primeira página", () async {
      api.paginas = [
        [_acerto(1, StatusPagamento.confirmado)],
        [_acerto(2, StatusPagamento.confirmado)],
      ];

      await provider.carregar();

      expect(idsNaTela(), [1]);
      expect(provider.temMais, isTrue);
    });

    test("atualizar apaga o acerto estornado no servidor, mesmo em várias páginas", () async {
      api.paginas = [
        [
          _acerto(1, StatusPagamento.confirmado),
          _acerto(2, StatusPagamento.confirmado),
          _acerto(3, StatusPagamento.confirmado),
        ],
      ];
      await provider.carregar();
      expect(idsNaTela(), hasLength(3));

      // O 3 foi estornado pelo pagador, e o que sobrou agora vem em duas
      // páginas: é aqui que o refresh de uma página só deixava passar.
      api.paginas = [
        [_acerto(1, StatusPagamento.confirmado)],
        [_acerto(2, StatusPagamento.confirmado)],
      ];
      await provider.atualizar();

      expect(idsNaTela(), unorderedEquals([1, 2]));
      expect(provider.temMais, isFalse);
    });

    test("acerto registrado offline sobe antes de a lista ser baixada", () async {
      api.semRede = true;
      await provider.registrar(recebedor: _bruna, valor: 50);
      api.semRede = false;

      api.paginas = [
        [_acerto(1, StatusPagamento.confirmado)],
        [_acertoDoGabriel(100)],
      ];
      await provider.atualizar();

      expect(api.registrados, [50]);
      // Subiu antes de baixar, então volta na listagem como uma linha só — e a
      // faxina do que sumiu não leva junto o que acabou de subir.
      expect(idsNaTela(), unorderedEquals([1, 100]));
    });
  });
}
