import 'package:allypay_app/model/auth/usuario.dart';

/// Resposta de `/auth/login` e `/auth/refresh`:
/// `{token, refreshToken, usuario:{id,nome,email}}`.
///
/// Lembrete da rotação: no refresh, o par `token`/`refreshToken` vem **novo** e
/// o antigo é revogado — sempre substituir os dois no storage.
class AuthSession {
  const AuthSession({
    required this.token,
    required this.refreshToken,
    required this.usuario,
  });

  final String token;
  final String refreshToken;
  final Usuario usuario;

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    return AuthSession(
      token: json['token'] as String,
      refreshToken: json['refreshToken'] as String,
      usuario: Usuario.fromJson(json['usuario'] as Map<String, dynamic>),
    );
  }
}
