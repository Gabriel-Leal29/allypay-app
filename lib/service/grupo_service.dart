import "package:flutter/foundation.dart";

import "package:allypay_app/core/network/api_exception.dart";
import "package:allypay_app/core/utils/identificador.dart";
import "package:allypay_app/database/repository/grupo_repository.dart";
import "package:allypay_app/model/auth/usuario_resumo.dart";
import "package:allypay_app/model/grupo/grupo.dart";
import "package:allypay_app/model/pagina.dart";
import "package:allypay_app/service/api/grupo_api.dart";

class GrupoService {
  const GrupoService(this._grupoApi, this._gruposRepository);

  final GrupoApi _grupoApi;
  final GrupoRepository _gruposRepository;

  /// O `usuarioId` atravessa a camada porque o cache é por conta: o aparelho
  /// pode guardar o grupo de mais de uma pessoa ao mesmo tempo.
  Future<List<Grupo>> lerCache(int usuarioId) => _gruposRepository.buscarGrupos(usuarioId);

  Future<Grupo?> lerCachePorId(int idLocal) => _gruposRepository.buscarGrupoPorIdLocal(idLocal);

  /// Uma página, para a lista que carrega aos poucos.
  Future<Pagina<Grupo>> sincronizar(int usuarioId, {int page = 0}) async {
    final noCache = await _gruposRepository.buscarIdsRemotosDosGrupos(usuarioId);
    final pagina = await _baixarPaginaESalvar(page, usuarioId);
    // Só quando a lista inteira coube na página dá para saber o que sumiu.
    if (pagina.unica) {
      await _gruposRepository.apagarGruposSumidos(noCache.difference(_idsDa(pagina)), usuarioId);
    }
    return pagina;
  }

  /// Todas as páginas: o dashboard soma os saldos de todos os grupos.
  Future<void> sincronizarTudo(int usuarioId) async {
    // Lido antes de baixar: o que entrar no cache durante a sincronização não
    // corre o risco de ser apagado por não estar nas páginas já baixadas.
    final noCache = await _gruposRepository.buscarIdsRemotosDosGrupos(usuarioId);
    final noServidor = <int>{};
    var page = 0;
    while (page < limiteDePaginas) {
      final pagina = await _baixarPaginaESalvar(page, usuarioId);
      noServidor.addAll(_idsDa(pagina));

      final proxima = pagina.proximaPagina;
      if (proxima == null) {
        // Só apaga com a lista inteira vista: se cair no meio, nada some.
        await _gruposRepository.apagarGruposSumidos(noCache.difference(noServidor), usuarioId);
        return;
      }
      page = proxima;
    }
  }

  /// Grupo que ainda não subiu não tem o que buscar: devolve o que está local.
  Future<Grupo?> sincronizarUm(int idLocal) async {
    final idRemoto = await _gruposRepository.buscarIdRemotoDoGrupo(idLocal);
    if (idRemoto == null) {
      return lerCachePorId(idLocal);
    }

    final salvo = await _gruposRepository.salvarGrupoDaApiNaLinha(idLocal, await _grupoApi.baixarGrupoPorId(idRemoto));
    // Null = a linha local está pendente e não foi tocada; aí o cache manda.
    return salvo ?? await lerCachePorId(idLocal);
  }

  /// Grupo que ainda não está no aparelho (quem acabou de ser adicionado) é
  /// baixado na hora, para o push ter para onde levar.
  Future<int?> sincronizarIdLocal(int idRemoto, int usuarioId) async {
    final local = await _gruposRepository.buscarIdLocalDoGrupo(idRemoto, usuarioId);
    if (local != null) {
      return local;
    }

    final salvo = await _gruposRepository.salvarGrupoDaApi(await _grupoApi.baixarGrupoPorId(idRemoto), usuarioId);
    return salvo?.idLocal;
  }

  Future<Grupo> criar(String nomeGrupo, {required UsuarioResumo dono}) async {
    final grupo = await _gruposRepository.salvarCriacaoDoGrupo(
      nomeGrupo: nomeGrupo,
      dono: dono,
      chaveIdempotencia: Identificador.uuidV4(),
    );

    try {
      return await enviarPendente(grupo);
    } on ApiException catch (e) {
      // Sem rede o grupo fica pendente; recusa de conteúdo desfaz o rascunho
      // e devolve o erro ao formulário, que ainda está aberto.
      if (!e.falhaDeRede) {
        await _gruposRepository.apagarGrupoComFilhos(grupo.idLocal!);
        rethrow;
      }
      return grupo;
    }
  }

  Future<Grupo> renomear(int idLocal, String nomeGrupo) async {
    final idRemoto = await _gruposRepository.buscarIdRemotoDoGrupo(idLocal);

    // Renomear um grupo que ainda não subiu é só trocar o nome do rascunho —
    // e só nesse caso vale a pena ler o grupo inteiro do disco.
    if (idRemoto == null) {
      return _gruposRepository.salvarEdicaoDoGrupo(await _exigirCache(idLocal), nomeGrupo);
    }

    final salvo = await _gruposRepository.salvarGrupoDaApiNaLinha(
      idLocal,
      await _grupoApi.enviarEdicaoDeGrupo(idRemoto, nomeGrupo),
    );
    return salvo ?? await _exigirCache(idLocal);
  }

  Future<Grupo> adicionarParticipante(int idLocal, String email) async {
    final idRemoto = await _exigirIdRemoto(idLocal);
    final salvo = await _gruposRepository.salvarGrupoDaApiNaLinha(
      idLocal,
      await _grupoApi.enviarAdicaoDeParticipante(idRemoto, email),
    );
    return salvo ?? await _exigirCache(idLocal);
  }

  Future<Grupo> removerParticipante(int idLocal, int usuarioId) async {
    final idRemoto = await _exigirIdRemoto(idLocal);
    final salvo = await _gruposRepository.salvarGrupoDaApiNaLinha(
      idLocal,
      await _grupoApi.enviarRemocaoDeParticipante(idRemoto, usuarioId),
    );
    return salvo ?? await _exigirCache(idLocal);
  }

  /// Grupo que nunca subiu morre no aparelho, com o que estava dentro dele.
  Future<void> excluir(int idLocal) async {
    final idRemoto = await _gruposRepository.buscarIdRemotoDoGrupo(idLocal);
    if (idRemoto != null) {
      await _grupoApi.enviarExclusaoDeGrupo(idRemoto);
    }
    await _gruposRepository.apagarGrupoComFilhos(idLocal);
  }

  /// As despesas e acertos do grupo esperam por este momento: sem id remoto,
  /// eles não têm para onde ir.
  ///
  /// Diferente de despesa e acerto, aqui nunca devolve null: grupo não tem fila
  /// de exclusão, então a linha não some no meio do envio.
  Future<Grupo> enviarPendente(Grupo grupo) async {
    if (!grupo.pendente || grupo.id != null) {
      return grupo;
    }

    final criado = await _grupoApi.enviarCriacaoDeGrupo(grupo.nomeGrupo, chaveIdempotencia: grupo.chaveIdempotencia);
    return _gruposRepository.marcarGrupoSincronizado(grupo, criado);
  }

  /// Para quem só tem o id em mãos — a tela, que segura um objeto que já pode
  /// ter envelhecido.
  Future<Grupo?> enviarPendentePorId(int idLocal) async {
    final grupo = await _gruposRepository.buscarGrupoPorIdLocal(idLocal);
    if (grupo == null) {
      return null;
    }
    return enviarPendente(grupo);
  }

  Future<void> enviarPendentes(int usuarioId) async {
    for (final pendente in await _gruposRepository.buscarGruposPendentes(usuarioId)) {
      try {
        await enviarPendente(pendente);
      } on ApiException catch (e) {
        // Um grupo recusado não pode travar a fila inteira.
        debugPrint("Grupo ${pendente.idLocal} não subiu: ${e.message}");
      }
    }
  }

  Future<Pagina<Grupo>> _baixarPaginaESalvar(int page, int usuarioId) async {
    final pagina = await _grupoApi.baixarPaginaDeGrupos(page: page);
    await _gruposRepository.salvarGruposDaApi(pagina.content, usuarioId);
    return pagina;
  }

  Set<int> _idsDa(Pagina<Grupo> pagina) => {for (final grupo in pagina.content) grupo.id!};

  Future<Grupo> _exigirCache(int idLocal) async {
    final grupo = await _gruposRepository.buscarGrupoPorIdLocal(idLocal);
    if (grupo == null) {
      throw ApiException.inesperada(StateError("Grupo nao esta no cache do aparelho."));
    }
    return grupo;
  }

  Future<int> _exigirIdRemoto(int idLocal) async {
    final idRemoto = await _gruposRepository.buscarIdRemotoDoGrupo(idLocal);
    if (idRemoto == null) {
      throw const ApiException(
        tipo: TipoFalha.semConexao,
        message: "Este grupo ainda não subiu. Conecte-se e tente de novo.",
      );
    }
    return idRemoto;
  }
}
