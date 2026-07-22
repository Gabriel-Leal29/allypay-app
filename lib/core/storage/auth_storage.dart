import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../features/auth/data/models/saved_account.dart';
import '../../features/auth/data/models/usuario.dart';

/// Fonte única de verdade dos tokens e da conta salva.
///
/// Dois níveis de persistência para os tokens:
/// - **memória** (`_accessToken`/`_refreshToken`): sempre disponíveis durante a
///   sessão atual — é daqui que o interceptor lê o Bearer.
/// - **secure storage**: só quando o usuário marca "manter login salvo"; é o que
///   permite religar a sessão depois de fechar o app.
///
/// A "conta salva" (nome/e-mail para o card) é independente e só é apagada em
/// "Esquecer esta conta".
class AuthStorage {
  AuthStorage([FlutterSecureStorage? secure])
    : _secure = secure ?? const FlutterSecureStorage();

  final FlutterSecureStorage _secure;

  static const _kAccess = 'auth_access_token';
  static const _kRefresh = 'auth_refresh_token';
  static const _kContaId = 'conta_salva_id';
  static const _kContaNome = 'conta_salva_nome';
  static const _kContaEmail = 'conta_salva_email';

  String? _accessToken;
  String? _refreshToken;

  /// Se a sessão atual está sendo persistida em disco (reflete "manter login").
  bool _persistida = false;

  String? get accessToken => _accessToken;
  String? get refreshToken => _refreshToken;

  // ── Tokens ────────────────────────────────────────────────────────────────

  /// Define o par de tokens da sessão recém-criada (login).
  /// [persistir] = manter login salvo depois de fechar o app.
  Future<void> definirTokens({
    required String access,
    required String refresh,
    required bool persistir,
  }) async {
    _accessToken = access;
    _refreshToken = refresh;
    _persistida = persistir;

    if (persistir) {
      await _secure.write(key: _kAccess, value: access);
      await _secure.write(key: _kRefresh, value: refresh);
    } else {
      // Garante que nenhuma sessão anterior fique persistida por engano.
      await _secure.delete(key: _kAccess);
      await _secure.delete(key: _kRefresh);
    }
  }

  /// Atualiza os tokens após uma rotação (refresh), mantendo a persistência
  /// atual — se a sessão era salva em disco, o novo par também é.
  Future<void> atualizarTokens({
    required String access,
    required String refresh,
  }) async {
    _accessToken = access;
    _refreshToken = refresh;

    if (_persistida) {
      await _secure.write(key: _kAccess, value: access);
      await _secure.write(key: _kRefresh, value: refresh);
    }
  }

  /// No start do app: tenta recarregar uma sessão persistida.
  /// Retorna o refresh token salvo, ou `null` se não houver sessão no aparelho.
  Future<String?> restaurarSessaoPersistida() async {
    final refresh = await _secure.read(key: _kRefresh);
    if (refresh == null) return null;

    _refreshToken = refresh;
    _accessToken = await _secure.read(key: _kAccess);
    _persistida = true;
    return refresh;
  }

  /// Limpa os tokens (logout ou refresh que falhou). Mantém a conta salva.
  Future<void> limparTokens() async {
    _accessToken = null;
    _refreshToken = null;
    _persistida = false;
    await _secure.delete(key: _kAccess);
    await _secure.delete(key: _kRefresh);
  }

  // ── Conta salva (card) ──────────────────────────────────────────────────────

  Future<void> salvarConta(Usuario usuario) async {
    await _secure.write(key: _kContaId, value: usuario.id.toString());
    await _secure.write(key: _kContaNome, value: usuario.nome);
    await _secure.write(key: _kContaEmail, value: usuario.email);
  }

  Future<SavedAccount?> lerConta() async {
    final email = await _secure.read(key: _kContaEmail);
    final nome = await _secure.read(key: _kContaNome);
    if (email == null || nome == null) return null;

    final idStr = await _secure.read(key: _kContaId);
    return SavedAccount(id: int.tryParse(idStr ?? ''), nome: nome, email: email);
  }

  /// "Esquecer esta conta": apaga tokens e conta salva de vez.
  Future<void> esquecerConta() async {
    await limparTokens();
    await _secure.delete(key: _kContaId);
    await _secure.delete(key: _kContaNome);
    await _secure.delete(key: _kContaEmail);
  }
}
