import "package:allypay_app/core/network/api_exception.dart";
import "package:allypay_app/database/repository/grupo_repository.dart";
import "package:allypay_app/database/repository/lembrete_repository.dart";
import "package:allypay_app/service/api/lembrete_api.dart";

/// O lembrete que o credor manda para o devedor. Não é offline-first: cutucar
/// alguém só faz sentido agora, então sem rede a ação falha em vez de entrar
/// na fila e chegar amanhã.
class LembreteService {
  const LembreteService(this._lembreteApi, this._lembretesRepository, this._gruposRepository);

  final LembreteApi _lembreteApi;
  final LembreteRepository _lembretesRepository;
  final GrupoRepository _gruposRepository;

  /// Devedor → quando foi lembrado pela última vez neste aparelho.
  Future<Map<int, DateTime>> lerCacheDeLembretes(int grupoLocal) {
    return _lembretesRepository.buscarLembretesDoGrupo(grupoLocal);
  }

  /// Grava o envio só depois do servidor aceitar: o limite de verdade é dele, e
  /// marcar antes esconderia o sininho sem o lembrete ter saído.
  Future<void> lembrar(int grupoLocal, int devedorId) async {
    final idRemoto = await _gruposRepository.buscarIdRemotoDoGrupo(grupoLocal);
    if (idRemoto == null) {
      throw const ApiException(
        tipo: TipoFalha.semConexao,
        message: "Este grupo ainda não subiu. Conecte-se e tente de novo.",
      );
    }

    try {
      await _lembreteApi.enviarLembreteDeDivida(idRemoto, devedorId);
    } on ApiException catch (e) {
      // 429 é o servidor dizendo que já houve lembrete hoje — pode ter partido
      // de outro aparelho. Anotar aqui deixa o sininho igual à resposta dele.
      if (e.statusCode == 429) {
        await _lembretesRepository.salvarEnvioDoLembrete(grupoLocal, devedorId, DateTime.now());
      }
      rethrow;
    }

    await _lembretesRepository.salvarEnvioDoLembrete(grupoLocal, devedorId, DateTime.now());
  }
}
