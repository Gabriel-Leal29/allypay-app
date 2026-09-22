import "package:allypay_app/database/repository/despesa_repository.dart";
import "package:allypay_app/database/repository/grupo_repository.dart";
import "package:allypay_app/database/repository/pagamento_repository.dart";
import "package:allypay_app/database/repository/sincronizacao_repository.dart";
import "package:allypay_app/model/auth/usuario.dart";
import "package:allypay_app/service/api/usuario_api.dart";

/// Regra do perfil do usuário logado.
///
/// Ao contrário de grupos, despesas e acertos, o perfil **não tem fila
/// offline** (decisão do projeto): sem rede a `ApiException` sobe e nada muda.
/// Por isso aqui a API vem primeiro e o banco depois — o inverso do resto do
/// app, onde grava-se local e sobe-se depois.
class PerfilService {
  const PerfilService(
    this._usuarioApi,
    this._gruposRepository,
    this._despesasRepository,
    this._pagamentosRepository,
    this._sincronizacaoRepository,
  );

  final UsuarioApi _usuarioApi;
  final GrupoRepository _gruposRepository;
  final DespesaRepository _despesasRepository;
  final PagamentoRepository _pagamentosRepository;
  final SincronizacaoRepository _sincronizacaoRepository;

  Future<Usuario> editarNome(String nome) async {
    final atualizado = await _usuarioApi.enviarEdicaoDePerfil(nome.trim());

    await _gruposRepository.salvarNomeDoUsuarioNosGrupos(atualizado.id, atualizado.nome);
    await _despesasRepository.salvarNomeDoUsuarioNasDespesas(atualizado.id, atualizado.nome);
    await _pagamentosRepository.salvarNomeDoUsuarioNosPagamentos(atualizado.id, atualizado.nome);

    return atualizado;
  }

  Future<Usuario> enviarFoto(String caminho) async {
    final atualizado = await _usuarioApi.enviarFoto(caminho);
    await _gruposRepository.salvarFotoDoUsuarioNosGrupos(atualizado.id, atualizado.fotoUrl);
    return atualizado;
  }

  Future<void> removerFoto(int usuarioId) async {
    await _usuarioApi.enviarExclusaoDaFoto();
    await _gruposRepository.salvarFotoDoUsuarioNosGrupos(usuarioId, null);
  }

  /// A API revoga todas as sessões ao trocar a senha. Nada muda no cache local,
  /// então aqui é só o repasse — quem avisa e desloga é a tela.
  Future<void> alterarSenha({required String senhaAtual, required String senhaNova}) {
    return _usuarioApi.enviarTrocaDeSenha(senhaAtual: senhaAtual, senhaNova: senhaNova);
  }

  /// Limpa o cache **desta** conta depois do 204; o que for de outra conta do
  /// mesmo aparelho continua onde está.
  Future<void> excluirConta(String senha, int usuarioId) async {
    await _usuarioApi.enviarExclusaoDaConta(senha);
    await _sincronizacaoRepository.apagarCacheDoUsuario(usuarioId);
  }
}
