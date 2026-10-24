import "package:dio/dio.dart";
import "package:drift/drift.dart" show Value;
import "package:drift/native.dart";
import "package:flutter_test/flutter_test.dart";

import "package:allypay_app/core/network/api_exception.dart";
import "package:allypay_app/database/app_database.dart";
import "package:allypay_app/database/repository/grupo_repository.dart";
import "package:allypay_app/model/auth/usuario_resumo.dart";
import "package:allypay_app/model/convite/convite.dart";
import "package:allypay_app/model/convite/status_convite.dart";
import "package:allypay_app/model/sync/estado_sync.dart";
import "package:allypay_app/service/api/convite_api.dart";
import "package:allypay_app/service/convite_service.dart";

const _grupoRemoto = 10;
const _gabriel = UsuarioResumo(id: 7, nome: "Gabriel");
const _bruna = UsuarioResumo(id: 8, nome: "Bruna");

class _ConviteApiFake extends ConviteApi {
  _ConviteApiFake() : super(Dio());

  /// (grupo remoto, e-mail) que chegaram ao servidor.
  final List<(int, String)> convitesEnviados = [];
  final List<int> aceitos = [];
  final List<int> recusados = [];

  List<Convite> pendentes = const [];

  @override
  Future<Convite> enviarConviteParaGrupo(int grupoId, String email) async {
    convitesEnviados.add((grupoId, email));
    return Convite(id: 99, grupoId: grupoId, grupoNome: "Viagem", convidado: _bruna, convidadoPor: _gabriel);
  }

  @override
  Future<List<Convite>> baixarMeusConvites() async => pendentes;

  @override
  Future<void> enviarAceiteDoConvite(int conviteId) async => aceitos.add(conviteId);

  @override
  Future<void> enviarRecusaDoConvite(int conviteId) async => recusados.add(conviteId);
}

void main() {
  late AppDatabase db;
  late _ConviteApiFake api;
  late ConviteService service;

  setUp(() {
    db = AppDatabase.paraTeste(NativeDatabase.memory());
    api = _ConviteApiFake();
    service = ConviteService(api, GrupoRepository(db));
  });
  tearDown(() => db.close());

  Future<int> cadastrarGrupo({int? idRemoto = _grupoRemoto}) {
    return db
        .into(db.grupos)
        .insert(
          GruposCompanion.insert(
            idRemoto: Value(idRemoto),
            usuarioId: _gabriel.id,
            nomeGrupo: "Viagem",
            estadoSync: idRemoto == null ? EstadoSync.criacaoPendente : EstadoSync.sincronizado,
          ),
        );
  }

  test("convidar vai com o id do grupo no servidor, não com o local", () async {
    final grupoLocal = await cadastrarGrupo();

    final convite = await service.convidar(grupoLocal, "bruna@exemplo.com");

    expect(api.convitesEnviados, [(_grupoRemoto, "bruna@exemplo.com")]);
    expect(convite.convidado.nome, "Bruna");
    expect(convite.status, StatusConvite.pendente);
  });

  test("grupo que ainda não subiu nem tenta a rede", () async {
    final grupoLocal = await cadastrarGrupo(idRemoto: null);

    // Não existe grupo no servidor para convidar alguém a entrar.
    await expectLater(service.convidar(grupoLocal, "bruna@exemplo.com"), throwsA(isA<ApiException>()));

    expect(api.convitesEnviados, isEmpty);
  });

  test("a lista de convites vem do servidor, sem passar por cache", () async {
    api.pendentes = [Convite(id: 99, grupoId: 10, grupoNome: "Viagem", convidado: _gabriel, convidadoPor: _bruna)];

    final convites = await service.lerConvites();

    expect(convites.single.grupoNome, "Viagem");
    expect(convites.single.convidadoPor.nome, "Bruna");
  });

  test("aceitar e recusar chamam o convite certo", () async {
    await service.aceitar(99);
    await service.recusar(100);

    expect(api.aceitos, [99]);
    expect(api.recusados, [100]);
  });
}
