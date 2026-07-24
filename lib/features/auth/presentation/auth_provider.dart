import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/storage/auth_storage.dart';
import '../data/auth_repository.dart';
import '../data/models/saved_account.dart';
import '../data/models/usuario.dart';

/// Estado de autenticação do app.
/// - `unknown`: ainda lendo o storage no start (mostra o splash);
/// - `authenticated` / `unauthenticated`: definem o redirect do router.
enum AuthStatus { unknown, authenticated, unauthenticated }

/// Estado global de autenticação (via `provider`).
///
/// Guarda o usuário logado e a conta salva, e orquestra login/logout/refresh
/// entre o [AuthRepository] e o [AuthStorage].
///
/// Princípio que atravessa a classe: **só o servidor pode encerrar uma sessão**.
/// Falha de rede nunca apaga tokens — senão uma queda de sinal obrigaria o
/// usuário a digitar a senha de novo, justamente quando ele não tem internet
/// para fazer login.
class AuthProvider extends ChangeNotifier {
  AuthProvider({required AuthRepository repository, required AuthStorage storage})
    : _repository = repository,
      _storage = storage;

  final AuthRepository _repository;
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
  /// descobre que a sessão foi revogada e pede a senha de volta.
  /// Retorna `null` em sucesso ou a mensagem de erro para a UI.
  Future<String?> entrarComSessaoSalva() async {
    final refreshToken = _storage.refreshToken;
    if (refreshToken == null) {
      _temSessaoSalva = false;
      notifyListeners();
      return 'Sua sessão não está mais salva. Entre com sua senha.';
    }

    _entrando = true;
    notifyListeners();

    try {
      final sessao = await _repository.refresh(refreshToken);
      await _storage.atualizarTokens(
        access: sessao.token,
        refresh: sessao.refreshToken,
      );
      await _storage.salvarConta(sessao.usuario);
      _usuario = sessao.usuario;
      _contaSalva = SavedAccount.fromUsuario(sessao.usuario);
      _emModoOffline = false;
      _entrando = false;
      _definirStatus(AuthStatus.authenticated);
      return null;
    } on ApiException catch (e) {
      _entrando = false;

      // O servidor recusou: a sessão acabou mesmo, precisa da senha.
      if (e.naoAutenticado || e.semPermissao) {
        await _storage.limparTokens();
        _temSessaoSalva = false;
        notifyListeners();
        return 'Sua sessão expirou. Entre com sua senha novamente.';
      }

      // Sem rede (ou API fora): confiamos na sessão salva e entramos offline.
      final usuarioSalvo = _usuarioDaContaSalva();
      if (usuarioSalvo != null) {
        _usuario = usuarioSalvo;
        _emModoOffline = true;
        _definirStatus(AuthStatus.authenticated);
        return null;
      }

      notifyListeners();
      return e.message;
    } catch (_) {
      _entrando = false;
      notifyListeners();
      return 'Não foi possível entrar. Tente novamente.';
    }
  }

  /// Faz login com e-mail e senha. Retorna `null` em sucesso ou a mensagem de
  /// erro para a UI.
  Future<String?> login({
    required String email,
    required String senha,
    required bool manterLogin,
  }) async {
    _entrando = true;
    notifyListeners();

    try {
      final sessao = await _repository.login(email, senha);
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
      _entrando = false;
      _definirStatus(AuthStatus.authenticated);
      return null;
    } on ApiException catch (e) {
      _entrando = false;
      notifyListeners();
      return e.message;
    } catch (_) {
      _entrando = false;
      notifyListeners();
      return 'Não foi possível entrar. Tente novamente.';
    }
  }

  /// Cria a conta e já entra. Retorna `null` em sucesso ou a mensagem de erro.
  ///
  /// O `/auth/register` responde 201 sem token, então o login vem encadeado —
  /// e é ele quem grava tokens, conta salva e status.
  Future<String?> cadastrar({
    required String nome,
    required String email,
    required String senha,
  }) async {
    _entrando = true;
    notifyListeners();

    try {
      await _repository.register(nome: nome, email: email, senha: senha);
    } on ApiException catch (e) {
      _entrando = false;
      notifyListeners();
      return e.message;
    } catch (_) {
      _entrando = false;
      notifyListeners();
      return 'Não foi possível criar sua conta. Tente novamente.';
    }

    final erro = await login(email: email, senha: senha, manterLogin: true);

    // A conta existe; só o login seguinte falhou (a rede caiu no meio, por ex.).
    // Repetir o cadastro daria "e-mail já em uso", então mandamos para o login.
    if (erro != null) {
      return 'Conta criada, mas não foi possível entrar agora. '
          'Use "Já tenho conta" para acessar.';
    }
    return null;
  }

  /// Sair: avisa a API e limpa os tokens. A conta salva permanece (para o card).
  Future<void> logout() async {
    final refreshToken = _storage.refreshToken;
    if (refreshToken != null) {
      try {
        await _repository.logout(refreshToken);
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
