import "package:dio/dio.dart";
import "package:drift/native.dart";
import "package:flutter_test/flutter_test.dart";

import "package:allypay_app/core/network/api_exception.dart";
import "package:allypay_app/database/app_database.dart";
import "package:allypay_app/database/repository/grupo_repository.dart";
import "package:allypay_app/model/auth/usuario_resumo.dart";
import "package:allypay_app/model/convite/convite.dart";
import "package:allypay_app/providers/convites_provider.dart";
import "package:allypay_app/service/api/convite_api.dart";
import "package:allypay_app/service/convite_service.dart";

const _gabriel = UsuarioResumo(id: 7, nome: "Gabriel");
const _bruna = UsuarioResumo(id: 8, nome: "Bruna");

Convite _convite(int id, String grupoNome) {
  return Convite(id: id, grupoId: id, grupoNome: grupoNome, convidado: _bruna, convidadoPor: _gabriel);
}

class _ConviteApiFake extends ConviteApi {
  _ConviteApiFake() : super(Dio());

  List<Convite> pendentes = const [];
  ApiException? falhaAoResponder;

  /// Quantas vezes a tela perguntou a lista ao servidor.
  int leituras = 0;

  @override
  Future<List<Convite>> baixarMeusConvites() async {
    leituras++;
    return pendentes;
  }

  @override
  Future<void> enviarAceiteDoConvite(int conviteId) async {
    if (falhaAoResponder != null) {
      throw falhaAoResponder!;
    }
  }

  @override
  Future<void> enviarRecusaDoConvite(int conviteId) async {
    if (falhaAoResponder != null) {
      throw falhaAoResponder!;
    }
  }
}

void main() {
  late AppDatabase db;
  late _ConviteApiFake api;
  late ConvitesProvider provider;

  setUp(() {
    db = AppDatabase.paraTeste(NativeDatabase.memory());
    api = _ConviteApiFake();
    provider = ConvitesProvider(ConviteService(api, GrupoRepository(db)));
  });
  tearDown(() => db.close());

  test("sem convite, a faixa não tem o que mostrar", () async {
    await provider.carregar();

    expect(provider.status, ConvitesStatus.pronto);
    expect(provider.vazio, isTrue);
  });

  test("aceitar tira o convite da lista na hora", () async {
    api.pendentes = [_convite(1, "Viagem"), _convite(2, "República")];
    await provider.carregar();

    await provider.aceitar(provider.convites.first);

    expect(provider.convites.map((c) => c.id), [2]);
  });

  test("recusar também tira", () async {
    api.pendentes = [_convite(1, "Viagem")];
    await provider.carregar();

    await provider.recusar(provider.convites.single);

    expect(provider.vazio, isTrue);
  });

  test("convite que o servidor recusa some da tela, com o erro subindo", () async {
    api.pendentes = [_convite(1, "Viagem")];
    await provider.carregar();

    // Alguém já havia respondido este convite em outro aparelho.
    api.falhaAoResponder = const ApiException(
      tipo: TipoFalha.dadoInvalido,
      message: "Este convite já foi respondido.",
      statusCode: 400,
    );
    api.pendentes = const [];

    await expectLater(provider.aceitar(provider.convites.single), throwsA(isA<ApiException>()));

    // Releu do servidor em vez de deixar na tela um convite que não existe mais.
    expect(api.leituras, 2);
    expect(provider.vazio, isTrue);
  });

  test("sem rede, a lista de grupos não fica refém do convite", () async {
    api.pendentes = const [];
    final servicoQuebrado = ConvitesProvider(ConviteService(_ApiSemRede(), GrupoRepository(db)));

    await servicoQuebrado.carregar();

    // Status de erro, mas sem exceção vazando: a tela de grupos continua de pé.
    expect(servicoQuebrado.status, ConvitesStatus.erro);
    expect(servicoQuebrado.vazio, isTrue);
  });
}

class _ApiSemRede extends ConviteApi {
  _ApiSemRede() : super(Dio());

  @override
  Future<List<Convite>> baixarMeusConvites() async {
    throw const ApiException(tipo: TipoFalha.semConexao, message: "Sem conexão.");
  }
}
