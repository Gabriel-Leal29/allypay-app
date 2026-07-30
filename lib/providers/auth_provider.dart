import 'package:flutter/foundation.dart';

import 'package:allypay_app/core/network/api_exception.dart';
import 'package:allypay_app/core/storage/auth_storage.dart';
import 'package:allypay_app/model/auth/saved_account.dart';
import 'package:allypay_app/model/auth/usuario.dart';
import 'package:allypay_app/service/auth_service.dart';

/// Estado de autenticação do app.
/// - `unknown`: ainda lendo o storage no start (mostra o splash);
/// - `authenticated` / `unauthenticated`: definem o redirect do router.
enum AuthStatus { unknown, authenticated, unauthenticated }

/// Estado global de autenticação (via `provider`).
///
/// Guarda o usuário logado e a conta salva, e orquestra login/logout/refresh
/// entre o [AuthService] e o [AuthStorage].
///
/// Princípio que atravessa a classe: **só o servidor pode encerrar uma sessão**.
/// Falha de rede nunca apaga tokens — senão uma queda de sinal obrigaria o
/// usuário a digitar a senha de novo, justamente quando ele não tem internet
/// para fazer login.
class AuthProvider extends ChangeNotifier {
  AuthProvider({required AuthService service, required AuthStorage storage})
    : _service = service,
      _storage = storage;

  final AuthService _service;
  final AuthStorage _storage;

  AuthStatus _status = AuthStatus.unknown;
  Usuario? _usuario;
  SavedAccount? _contaSalva;
  bool _entrando = false;
  bool _temSessaoSalva = false;
  bool _emModoOffline = false;

  AuthStatus get status => _status;
  Usuario? get usuario => _usuario;
  SavedAccount? get contaSalva => _contaSalva;

  /// Login/entrada em andamento (para mostrar progresso na tela).
  bool get entrando => _entrando;

  /// Há tokens guardados no aparelho — o card pode oferecer "toque para entrar"
  /// sem pedir senha.
  bool get temSessaoSalva => _temSessaoSalva;

  /// Entramos sem conseguir falar com a API: a sessão salva foi aceita, mas os
  /// dados podem estar desatualizados. Gancho para o cache local da etapa 8.
  bool get emModoOffline => _emModoOffline;

  /// No start do app: apenas lê o que está guardado. **Não** chama a rede — quem
  /// dispara o refresh é o toque no card, para o usuário ver o que está
  /// acontecendo (e para o app abrir instantaneamente).
  Future<void> bootstrap() async {
    _contaSalva = await _storage.lerConta();
    _temSessaoSalva = await _storage.restaurarSessaoPersistida() != null;
    _definirStatus(AuthStatus.unauthenticated);
  }

  /// Entra usando a sessão guardada, sem senha ("toque para entrar").
  ///
  /// Três desfechos: renova e entra; entra em modo offline (sem rede); ou
  /// lança [ApiException] porque a sessão foi revogada e a senha é necessária.
  Future<void> entrarComSessaoSalva() async {
    final refreshToken = _storage.refreshToken;
    if (refreshToken == null) {
      _temSessaoSalva = false;
      notifyListeners();
      throw const ApiException(
        tipo: TipoFalha.naoAutenticado,
        message: 'Sua sessão não está mais salva. Entre com sua senha.',
      );
    }

    _entrando = true;
    notifyListeners();

    try {
      final sessao = await _service.refresh(refreshToken);
      await _storage.atualizarTokens(
        access: sessao.token,
        refresh: sessao.refreshToken,
      );
      await _storage.salvarConta(sessao.usuario);
      _usuario = sessao.usuario;
      _contaSalva = SavedAccount.fromUsuario(sessao.usuario);
      _emModoOffline = false;
      _definirStatus(AuthStatus.authenticated);
    } on ApiException catch (e) {
      // O servidor recusou: a sessão acabou mesmo, precisa da senha.
      if (e.naoAutenticado || e.semPermissao) {
        await _storage.limparTokens();
        _temSessaoSalva = false;
        throw const ApiException(
          tipo: TipoFalha.naoAutenticado,
          message: 'Sua sessão expirou. Entre com sua senha novamente.',
        );
      }

      // Não deu para confirmar (sem rede, API fora, 5xx): confiamos na sessão
      // salva e entramos offline. Sem conta salva não há o que mostrar — sobe.
      final usuarioSalvo = _usuarioDaContaSalva();
      if (usuarioSalvo == null) rethrow;

      _usuario = usuarioSalvo;
      _emModoOffline = true;
      _definirStatus(AuthStatus.authenticated);
    } finally {
      _entrando = false;
      notifyListeners();
    }
  }

  /// Faz login com e-mail e senha. Lança [ApiException] se não der certo.
  Future<void> login({
    required String email,
    required String senha,
    required bool manterLogin,
  }) async {
    _entrando = true;
    notifyListeners();

    try {
      final sessao = await _service.login(email, senha);
      await _storage.definirTokens(
        access: sessao.token,
        refresh: sessao.refreshToken,
        persistir: manterLogin,
      );
      await _storage.salvarConta(sessao.usuario);
      _usuario = sessao.usuario;
      _contaSalva = SavedAccount.fromUsuario(sessao.usuario);
      _temSessaoSalva = manterLogin;
      _emModoOffline = false;
      _definirStatus(AuthStatus.authenticated);
    } finally {
      // Roda no sucesso e no erro: a exceção sobe, mas o botão sempre volta.
      _entrando = false;
      notifyListeners();
    }
  }

  /// Cria a conta e já entra. Lança [ApiException] se não der certo.
  ///
  /// O `/auth/register` responde 201 sem token, então o login vem encadeado —
  /// e é ele quem grava tokens, conta salva e status.
  Future<void> cadastrar({
    required String nome,
    required String email,
    required String senha,
  }) async {
    _entrando = true;
    notifyListeners();

    try {
      await _service.register(nome: nome, email: email, senha: senha);
    } finally {
      _entrando = false;
      notifyListeners();
    }

    try {
      await login(email: email, senha: senha, manterLogin: true);
    } on ApiException catch (e) {
      // A conta existe; só o login seguinte falhou (a rede caiu no meio, por
      // ex.). Repetir o cadastro daria "e-mail já em uso", então trocamos a
      // mensagem para mandar o usuário ao login — o tipo da falha continua o
      // mesmo, para a tela decidir como mostrar.
      throw ApiException(
        tipo: e.tipo,
        message: 'Conta criada, mas não foi possível entrar agora. '
            'Use "Já tenho conta" para acessar.',
        statusCode: e.statusCode,
        causa: e,
      );
    }
  }

  /// Sair: avisa a API e limpa os tokens. A conta salva permanece (para o card).
  Future<void> logout() async {
    final refreshToken = _storage.refreshToken;
    if (refreshToken != null) {
      try {
        await _service.logout(refreshToken);
      } catch (_) {
        // Logout é idempotente; se a rede falhar, seguimos limpando local.
      }
    }
    await _storage.limparTokens();
    _usuario = null;
    _temSessaoSalva = false;
    _emModoOffline = false;
    _definirStatus(AuthStatus.unauthenticated);
  }

  /// "Esquecer esta conta": remove tokens e a conta salva do card.
  Future<void> esquecerConta() async {
    await _storage.esquecerConta();
    _usuario = null;
    _contaSalva = null;
    _temSessaoSalva = false;
    _emModoOffline = false;
    _definirStatus(AuthStatus.unauthenticated);
  }

  /// Chamado pelo interceptor quando o **servidor** recusa o refresh: o storage
  /// já foi limpo, aqui só refletimos no estado para cair no login.
  void handleSessionExpired() {
    if (_status == AuthStatus.unauthenticated) return;
    _usuario = null;
    _temSessaoSalva = false;
    _emModoOffline = false;
    _definirStatus(AuthStatus.unauthenticated);
  }

  /// Monta o usuário a partir da conta salva, para entrar sem falar com a API.
  Usuario? _usuarioDaContaSalva() {
    final conta = _contaSalva;
    final id = conta?.id;
    if (conta == null || id == null) return null;
    return Usuario(id: id, nome: conta.nome, email: conta.email);
  }

  void _definirStatus(AuthStatus status) {
    _status = status;
    notifyListeners();
  }
}
