import "package:allypay_app/core/network/api_exception.dart";
import "package:allypay_app/database/repository/grupo_repository.dart";
import "package:allypay_app/model/convite/convite.dart";
import "package:allypay_app/service/api/convite_api.dart";

class ConviteService {
  const ConviteService(this._conviteApi, this._gruposRepository);

  final ConviteApi _conviteApi;
  final GrupoRepository _gruposRepository;

  // O grupo precisa existir no servidor: a tela já esconde o botão nesse caso,
  // isto é o cinto de segurança.
  Future<Convite> convidar(int grupoLocal, String email) async {
    final idRemoto = await _gruposRepository.buscarIdRemotoDoGrupo(grupoLocal);
    if (idRemoto == null) {
      throw const ApiException(
        tipo: TipoFalha.semConexao,
        message: "Este grupo ainda não subiu. Conecte-se e tente de novo.",
      );
    }

    return _conviteApi.enviarConviteParaGrupo(idRemoto, email);
  }

  Future<List<Convite>> lerConvites() => _conviteApi.baixarMeusConvites();

  Future<void> aceitar(int conviteId) => _conviteApi.enviarAceiteDoConvite(conviteId);

  Future<void> recusar(int conviteId) => _conviteApi.enviarRecusaDoConvite(conviteId);
}
