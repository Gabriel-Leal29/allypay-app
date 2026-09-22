import "dart:async";

import "package:flutter/foundation.dart";

import "package:allypay_app/core/network/api_exception.dart";
import "package:allypay_app/core/storage/auth_storage.dart";
import "package:allypay_app/model/auth/saved_account.dart";
import "package:allypay_app/model/auth/usuario.dart";
import "package:allypay_app/service/api/auth_api.dart";
import "package:allypay_app/service/notificacao_service.dart";
import "package:allypay_app/service/perfil_service.dart";

enum AuthStatus { unknown, authenticated, unauthenticated }

/// Estado global de autenticação (via `provider`).
class AuthProvider extends ChangeNotifier {
  AuthProvider({
    required AuthApi api,
    required PerfilService perfilService,
    required NotificacaoService notificacaoService,
    required AuthStorage storage,
  }) : _api = api,
       _perfilService = perfilService,
       _notificacaoService = notificacaoService,
       _storage = storage;

  final AuthApi _api;
  final PerfilService _perfilService;
  final NotificacaoService _notificacaoService;
  final AuthStorage _storage;

  /// Sair não pode ficar preso esperando o FCM responder.
  static const _limiteDoPush = Duration(seconds: 5);

  AuthStatus _status = AuthStatus.unknown;
  Usuario? _usuario;
  SavedAccount? _contaSalva;
  bool _entrando = false;
  bool _temSessaoSalva = false;

  AuthStatus get status => _status;
  Usuario? get usuario => _usuario;
  SavedAccount? get contaSalva => _contaSalva;

  bool get entrando => _entrando;
  bool get temSessaoSalva => _temSessaoSalva;

  /// Só lê o storage: **não** chama a rede, para o app abrir instantaneamente.
  /// Quem dispara o refresh é o toque no card da conta salva.
  Future<void> bootstrap() async {
    _contaSalva = await _storage.lerConta();
    _temSessaoSalva = await _storage.restaurarSessaoPersistida() != null;
    _definirStatus(AuthStatus.unauthenticated);
  }

  Future<void> entrarComSessaoSalva() async {
    final refreshToken = _storage.refreshToken;
    if (refreshToken == null) {
      _temSessaoSalva = false;
      notifyListeners();
      throw const ApiException(
        tipo: TipoFalha.naoAutenticado,
        message: "Sua sessão não está mais salva. Entre com sua senha.",
      );
    }

    _entrando = true;
    notifyListeners();

    try {
      final sessao = await _api.enviarRefresh(refreshToken);
      await _storage.atualizarTokens(access: sessao.token, refresh: sessao.refreshToken);
      await _storage.salvarConta(sessao.usuario);
      _usuario = sessao.usuario;
      _contaSalva = SavedAccount.fromUsuario(sessao.usuario);
      _definirStatus(AuthStatus.authenticated);
      unawaited(_semBloquear("registrar o aparelho", _notificacaoService.registrarAparelho));
    } on ApiException catch (e) {
      // O servidor recusou: a sessão acabou mesmo, precisa da senha.
      if (e.naoAutenticado || e.semPermissao) {
        await _storage.limparTokens();
        _temSessaoSalva = false;
        throw const ApiException(
          tipo: TipoFalha.naoAutenticado,
          message: "Sua sessão expirou. Entre com sua senha novamente.",
        );
      }

      // Não deu para confirmar (sem rede, API fora, 5xx): confiamos na sessão
      // salva e entramos offline. Sem conta salva não há o que mostrar.
      final usuarioSalvo = _usuarioDaContaSalva();
      if (usuarioSalvo == null) {
        rethrow;
      }

      _usuario = usuarioSalvo;
      _definirStatus(AuthStatus.authenticated);
    } finally {
      _entrando = false;
      notifyListeners();
    }
  }

  Future<void> login({required String email, required String senha, required bool manterLogin}) async {
    _entrando = true;
    notifyListeners();

    try {
      final sessao = await _api.enviarLogin(email, senha);
      await _storage.definirTokens(access: sessao.token, refresh: sessao.refreshToken, persistir: manterLogin);
      await _storage.salvarConta(sessao.usuario);
      _usuario = sessao.usuario;
      _contaSalva = SavedAccount.fromUsuario(sessao.usuario);
      _temSessaoSalva = manterLogin;
      _definirStatus(AuthStatus.authenticated);
      unawaited(_semBloquear("registrar o aparelho", _notificacaoService.registrarAparelho));
    } finally {
      // Roda no sucesso e no erro: a exceção sobe, mas o botão sempre volta.
      _entrando = false;
      notifyListeners();
    }
  }

  Future<void> cadastrar({required String nome, required String email, required String senha}) async {
    _entrando = true;
    notifyListeners();

    try {
      await _api.enviarCadastro(nome: nome, email: email, senha: senha);
    } finally {
      _entrando = false;
      notifyListeners();
    }

    try {
      await login(email: email, senha: senha, manterLogin: true);
    } on ApiException catch (e) {
      // A conta existe; só o login seguinte falhou. Repetir o cadastro daria
      // "e-mail já em uso", então mandamos o usuário ao login. O tipo da falha
      // continua o mesmo, para a tela decidir como mostrar.
      throw ApiException(
        tipo: e.tipo,
        message:
            "Conta criada, mas não foi possível entrar agora. "
            'Use "Já tenho conta" para acessar.',
        statusCode: e.statusCode,
        causa: e,
      );
    }
  }

  Future<void> solicitarCodigoDeRecuperacao(String email) => _api.enviarSolicitacaoDeCodigo(email);

  Future<void> redefinirSenha({required String email, required String codigo, required String senhaNova}) async {
    await _api.enviarRedefinicaoDeSenha(email: email, codigo: codigo, senhaNova: senhaNova);

    await _storage.limparTokens();
    _temSessaoSalva = false;
    _usuario = null;
    _definirStatus(AuthStatus.unauthenticated);
  }

  /// O service sobe o nome e acerta o cache; aqui fica só o que é estado de
  /// sessão — o usuário em memória e a conta salva do card de login.
  Future<void> editarNome(String nome) async {
    final atualizado = await _perfilService.editarNome(nome);
    _usuario = atualizado;
    await _storage.salvarConta(atualizado);
    _contaSalva = SavedAccount.fromUsuario(atualizado);
    notifyListeners();
  }

  Future<void> enviarFoto(String caminho) async {
    _usuario = await _perfilService.enviarFoto(caminho);
    notifyListeners();
  }

  Future<void> removerFoto() async {
    final atual = _usuario;
    if (atual == null) {
      return;
    }

    await _perfilService.removerFoto(atual.id);
    _usuario = Usuario(id: atual.id, nome: atual.nome, email: atual.email);
    notifyListeners();
  }

  /// Chamado pelo interceptor a cada refresh automático bem-sucedido.
  void aoRenovarSessao(Usuario usuario) {
    _usuario = usuario;
    notifyListeners();
  }

  Future<void> alterarSenha({required String senhaAtual, required String senhaNova}) {
    return _perfilService.alterarSenha(senhaAtual: senhaAtual, senhaNova: senhaNova);
  }

  Future<void> logout() async {
    // Primeiro o aparelho: o DELETE precisa do Bearer que o logout revoga.
    await _semBloquear("remover o aparelho", _notificacaoService.removerAparelho, limite: _limiteDoPush);
    await _semBloquear("esquecer o aparelho", _notificacaoService.esquecerAparelho, limite: _limiteDoPush);

    final refreshToken = _storage.refreshToken;
    if (refreshToken != null) {
      try {
        await _api.enviarLogout(refreshToken);
      } catch (_) {
        // Logout é idempotente; se a rede falhar, seguimos limpando local.
      }
    }
    await _storage.limparTokens();
    _usuario = null;
    _temSessaoSalva = false;
    _definirStatus(AuthStatus.unauthenticated);
  }

  Future<void> excluirConta(String senha) async {
    final usuarioId = _usuario?.id;
    if (usuarioId == null) {
      return;
    }

    await _perfilService.excluirConta(senha, usuarioId);
    await esquecerConta();
  }

  Future<void> esquecerConta() async {
    unawaited(_semBloquear("esquecer o aparelho", _notificacaoService.esquecerAparelho));
    await _storage.esquecerConta();
    _usuario = null;
    _contaSalva = null;
    _temSessaoSalva = false;
    _definirStatus(AuthStatus.unauthenticated);
  }

  /// Chamado pelo interceptor quando o servidor recusa o refresh. O storage já
  /// foi limpo lá; aqui só refletimos no estado.
  void handleSessionExpired() {
    if (_status == AuthStatus.unauthenticated) {
      return;
    }
    // Sem sessão não há como avisar a API; invalidar o token já corta o envio.
    unawaited(_semBloquear("esquecer o aparelho", _notificacaoService.esquecerAparelho));
    _usuario = null;
    _temSessaoSalva = false;
    _definirStatus(AuthStatus.unauthenticated);
  }

  Future<void> _semBloquear(String acao, Future<void> Function() executar, {Duration? limite}) async {
    try {
      final execucao = executar();
      await (limite == null ? execucao : execucao.timeout(limite));
    } on ApiException catch (e) {
      debugPrint("Push: não foi possível $acao: ${e.message}");
    } on Exception catch (e) {
      debugPrint("Push: não foi possível $acao: $e");
    }
  }

  Usuario? _usuarioDaContaSalva() {
    final conta = _contaSalva;
    final id = conta?.id;
    if (conta == null || id == null) {
      return null;
    }
    return Usuario(id: id, nome: conta.nome, email: conta.email);
  }

  void _definirStatus(AuthStatus status) {
    _status = status;
    notifyListeners();
  }
}
