import 'package:flutter/foundation.dart';

import 'package:allypay_app/core/network/api_exception.dart';
import 'package:allypay_app/core/utils/identificador.dart';
import 'package:allypay_app/database/repository/grupo_repository.dart';
import 'package:allypay_app/model/auth/usuario_resumo.dart';
import 'package:allypay_app/model/grupo/grupo.dart';
import 'package:allypay_app/model/pagina.dart';
import 'package:allypay_app/service/api/grupo_api.dart';

class GrupoService {
  const GrupoService(this._grupoApi, this._gruposRepository);

  final GrupoApi _grupoApi;
  final GrupoRepository _gruposRepository;

  Future<List<Grupo>> lerCache() => _gruposRepository.todos();

  Future<Grupo?> lerCacheDeUm(int idLocal) =>
      _gruposRepository.porIdLocal(idLocal);

  Future<Pagina<Grupo>> sincronizar({int page = 0}) async {
    final pagina = await _grupoApi.listar(page: page);
    await _gruposRepository.gravarDaApi(
      pagina.content,
      primeiraPagina: page == 0,
    );
    return pagina;
  }

  /// Todas as páginas: o dashboard soma os saldos de todos os grupos.
  Future<void> sincronizarTudo() async {
    var pagina = 0;
    while (pagina < 50) {
      final proxima = (await sincronizar(page: pagina)).proximaPagina;
      if (proxima == null) return;
      pagina = proxima;
    }
  }

  /// Grupo que ainda não subiu não tem o que buscar: devolve o que está local.
  Future<Grupo?> buscar(int idLocal) async {
    final idRemoto = await _gruposRepository.idRemotoDe(idLocal);
    if (idRemoto == null) return lerCacheDeUm(idLocal);

    await _gruposRepository.salvar(await _grupoApi.buscar(idRemoto));
    return lerCacheDeUm(idLocal);
  }

  Future<Grupo> criar(String nomeGrupo, {required UsuarioResumo dono}) async {
    final idLocal = await _gruposRepository.inserirPendente(
      nomeGrupo: nomeGrupo,
      dono: dono,
      chaveIdempotencia: Identificador.uuidV4(),
    );

    try {
      await enviarPendente(idLocal);
    } on ApiException catch (e) {
      // Sem rede o grupo fica pendente; recusa de conteúdo desfaz o rascunho
      // e devolve o erro ao formulário, que ainda está aberto.
      if (!e.falhaDeRede) {
        await _gruposRepository.apagarComFilhos(idLocal);
        rethrow;
      }
    }
    return (await lerCacheDeUm(idLocal))!;
  }

  Future<Grupo> renomear(int idLocal, String nomeGrupo) async {
    final idRemoto = await _gruposRepository.idRemotoDe(idLocal);

    // Renomear um grupo que ainda não subiu é só trocar o nome do rascunho.
    if (idRemoto == null) {
      await _gruposRepository.renomearLocal(idLocal, nomeGrupo);
    } else {
      await _gruposRepository.salvar(
        await _grupoApi.renomear(idRemoto, nomeGrupo),
      );
    }
    return (await lerCacheDeUm(idLocal))!;
  }

  Future<Grupo> adicionarParticipante(int idLocal, String email) async {
    final idRemoto = await _exigirIdRemoto(idLocal);
    await _gruposRepository.salvar(
      await _grupoApi.adicionarParticipante(idRemoto, email),
    );
    return (await lerCacheDeUm(idLocal))!;
  }

  Future<Grupo> removerParticipante(int idLocal, int usuarioId) async {
    final idRemoto = await _exigirIdRemoto(idLocal);
    await _gruposRepository.salvar(
      await _grupoApi.removerParticipante(idRemoto, usuarioId),
    );
    return (await lerCacheDeUm(idLocal))!;
  }

  /// Grupo que nunca subiu morre no aparelho, com o que estava dentro dele.
  Future<void> excluir(int idLocal) async {
    final idRemoto = await _gruposRepository.idRemotoDe(idLocal);
    if (idRemoto != null) await _grupoApi.excluir(idRemoto);
    await _gruposRepository.apagarComFilhos(idLocal);
  }

  /// As despesas e acertos do grupo esperam por este momento: sem id remoto,
  /// eles não têm para onde ir.
  Future<void> enviarPendente(int idLocal) async {
    final grupo = await _gruposRepository.porIdLocal(idLocal);
    if (grupo == null || !grupo.pendente || grupo.id != null) return;

    final criado = await _grupoApi.criar(
      grupo.nomeGrupo,
      chaveIdempotencia: grupo.chaveIdempotencia,
    );
    await _gruposRepository.marcarSincronizado(idLocal, criado);
  }

  Future<void> enviarPendentes() async {
    for (final pendente in await _gruposRepository.pendentes()) {
      try {
        await enviarPendente(pendente.idLocal!);
      } on ApiException catch (e) {
        // Um grupo recusado não pode travar a fila inteira.
        debugPrint('Grupo ${pendente.idLocal} não subiu: ${e.message}');
      }
    }
  }

  Future<int> _exigirIdRemoto(int idLocal) async {
    final idRemoto = await _gruposRepository.idRemotoDe(idLocal);
    if (idRemoto == null) {
      throw const ApiException(
        tipo: TipoFalha.semConexao,
        message: 'Este grupo ainda não subiu. Conecte-se e tente de novo.',
      );
    }
    return idRemoto;
  }
}
