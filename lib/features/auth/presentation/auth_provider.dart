import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/storage/auth_storage.dart';
import '../data/auth_repository.dart';
import '../data/models/saved_account.dart';
import '../data/models/usuario.dart';

/// Estado de autenticação do app.
/// - `unknown`: ainda decidindo no start (mostra o splash);
/// - `authenticated` / `unauthenticated`: definem o redirect do router.
enum AuthStatus { unknown, authenticated, unauthenticated }

/// Estado global de autenticação (via `provider`).
///
/// Guarda o usuário logado e a conta salva, e orquestra login/logout/refresh
/// entre o [AuthRepository] e o [AuthStorage].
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

  AuthStatus get status => _status;
  Usuario? get usuario => _usuario;
  SavedAccount? get contaSalva => _contaSalva;

  /// Login em andamento (para o botão da tela mostrar progresso).
  bool get entrando => _entrando;

  /// No start do app: religa a sessão persistida, se houver.
  ///
  /// Se existir refresh token salvo, tenta renová-lo (o antigo pode ter
  /// expirado); sucesso entra direto, falha cai no login mantendo a conta salva.
  Future<void> bootstrap() async {
    _contaSalva = await _storage.lerConta();

    final refreshToken = await _storage.restaurarSessaoPersistida();
    if (refreshToken == null) {
      _definirStatus(AuthStatus.unauthenticated);
      return;
    }

    try {
      final sessao = await _repository.refresh(refreshToken);
      await _storage.atualizarTokens(
        access: sessao.token,
        refresh: sessao.refreshToken,
      );
      await _storage.salvarConta(sessao.usuario);
      _usuario = sessao.usuario;
      _contaSalva = SavedAccount.fromUsuario(sessao.usuario);
      _definirStatus(AuthStatus.authenticated);
    } catch (_) {
      await _storage.limparTokens();
      _definirStatus(AuthStatus.unauthenticated);
    }
  }

  /// Faz login. Retorna `null` em sucesso ou a mensagem de erro para a UI.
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
    _definirStatus(AuthStatus.unauthenticated);
  }

  /// "Esquecer esta conta": remove tokens e a conta salva do card.
  Future<void> esquecerConta() async {
    await _storage.esquecerConta();
    _usuario = null;
    _contaSalva = null;
    _definirStatus(AuthStatus.unauthenticated);
  }

  /// Chamado pelo interceptor quando o refresh falha no meio de uma sessão:
  /// o storage já foi limpo, aqui só refletimos no estado para cair no login.
  void handleSessionExpired() {
    if (_status == AuthStatus.unauthenticated) return;
    _usuario = null;
    _definirStatus(AuthStatus.unauthenticated);
  }

  void _definirStatus(AuthStatus status) {
    _status = status;
    notifyListeners();
  }
}
