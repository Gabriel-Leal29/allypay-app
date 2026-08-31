import 'package:flutter/material.dart';

import 'package:allypay_app/model/auth/usuario.dart';

/// Avatar do usuário: a foto quando existe, a inicial do nome quando não.
///
/// A `fotoUrl` é assinada e temporária, e o app é offline-first — então falhar
/// ao carregar é situação normal, não erro: sem rede, ou com a URL vencida,
/// cai na inicial em vez de mostrar ícone quebrado.
class AvatarPerfil extends StatelessWidget {
  const AvatarPerfil({
    super.key,
    required this.usuario,
    this.raio = 28,
    this.carregando = false,
  });

  final Usuario? usuario;
  final double raio;
  final bool carregando;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final url = usuario?.fotoUrl;

    if (carregando) {
      return CircleAvatar(
        radius: raio,
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
        child: SizedBox(
          height: raio * 0.8,
          width: raio * 0.8,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: theme.colorScheme.onPrimary,
          ),
        ),
      );
    }

    return CircleAvatar(
      radius: raio,
      backgroundColor: theme.colorScheme.primary,
      foregroundColor: theme.colorScheme.onPrimary,
      // `foregroundImage` (e não `backgroundImage`) porque ele cai no `child`
      // sozinho quando a imagem falha — é o fallback que queremos.
      foregroundImage: url == null ? null : NetworkImage(url),
      onForegroundImageError: url == null ? null : (_, _) {},
      child: Text(
        _inicial(usuario?.nome),
        style: TextStyle(fontSize: raio * 0.8, fontWeight: FontWeight.w700),
      ),
    );
  }

  String _inicial(String? nome) {
    final limpo = (nome ?? '').trim();
    return limpo.isEmpty ? '?' : limpo.substring(0, 1).toUpperCase();
  }
}
