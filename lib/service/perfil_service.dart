import 'package:allypay_app/database/repository/despesa_repository.dart';
import 'package:allypay_app/database/repository/grupo_repository.dart';
import 'package:allypay_app/database/repository/pagamento_repository.dart';
import 'package:allypay_app/model/auth/usuario.dart';
import 'package:allypay_app/service/api/usuario_api.dart';

/// Regra do perfil do usuário logado.
///
/// Ao contrário de grupos, despesas e acertos, o perfil **não tem fila
/// offline** (decisão do projeto): sem rede a `ApiException` sobe e nada muda.
/// Por isso aqui a API vem primeiro e o banco depois — o inverso do resto do
/// app, onde grava-se local e sobe-se depois.
class PerfilService {
  const PerfilService(this._usuarioApi, this._gruposRepository, this._despesasRepository, this._pagamentosRepository);

  final UsuarioApi _usuarioApi;
  final GrupoRepository _gruposRepository;
  final DespesaRepository _despesasRepository;
  final PagamentoRepository _pagamentosRepository;

  /// O nome do usuário está copiado em quatro tabelas do cache (participantes,
  /// dono do grupo, "pago por" da despesa e os dois lados do acerto). A
  /// sincronização reescreveria todas elas, mas só quando cada tela sincroniza:
  /// atualizar aqui evita o nome antigo aparecer nesse intervalo — e cobre o
  /// caso de o usuário renomear e perder a rede logo em seguida.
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
}
