import "package:flutter/material.dart";

import "package:allypay_app/model/auth/usuario_resumo.dart";

class AvatarIniciais extends StatelessWidget {
  const AvatarIniciais({super.key, required this.usuario, this.raio = 17, this.comBorda = false});

  final UsuarioResumo usuario;
  final double raio;

  /// Contorno na cor da superfície — usado quando os avatares se sobrepõem.
  final bool comBorda;

  static const _paleta = [
    Color(0xFF3E7BFA),
    Color(0xFFE0559B),
    Color(0xFF8B5CF6),
    Color(0xFF0EA5E9),
    Color(0xFFE6902A),
    Color(0xFF14B8A6),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cor = _paleta[usuario.id.abs() % _paleta.length];
    final url = usuario.fotoUrl;

    final avatar = CircleAvatar(
      radius: raio,
      backgroundColor: cor,
      // `foregroundImage` (e não `backgroundImage`) porque ele cai no `child`
      // sozinho quando a imagem falha — é o fallback que queremos.
      foregroundImage: url == null ? null : NetworkImage(url),
      onForegroundImageError: url == null ? null : (_, _) {},
      child: Text(
        _iniciais(usuario.nome),
        style: TextStyle(color: Colors.white, fontSize: raio * 0.72, fontWeight: FontWeight.w700, height: 1),
      ),
    );

    if (!comBorda) {
      return avatar;
    }

    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: theme.colorScheme.surfaceContainerLowest, width: 2),
      ),
      child: avatar,
    );
  }

  static String _iniciais(String nome) {
    final partes = nome.trim().split(RegExp(r"\s+")).where((p) => p.isNotEmpty);
    if (partes.isEmpty) {
      return "?";
    }
    if (partes.length == 1) {
      return partes.first[0].toUpperCase();
    }
    return (partes.first[0] + partes.last[0]).toUpperCase();
  }
}

class PilhaAvatares extends StatelessWidget {
  const PilhaAvatares({super.key, required this.usuarios, this.maximo = 3, this.raio = 15});

  final List<UsuarioResumo> usuarios;
  final int maximo;
  final double raio;

  @override
  Widget build(BuildContext context) {
    if (usuarios.isEmpty) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final cabem = usuarios.length <= maximo ? usuarios.length : maximo - 1;
    final restantes = usuarios.length - cabem;
    final sobreposicao = raio * 0.6;

    return SizedBox(
      height: raio * 2 + 4,
      width: (cabem + (restantes > 0 ? 1 : 0)) * (raio * 2 - sobreposicao) + sobreposicao + 4,
      child: Stack(
        children: [
          for (var i = 0; i < cabem; i++)
            Positioned(
              left: i * (raio * 2 - sobreposicao),
              child: AvatarIniciais(usuario: usuarios[i], raio: raio, comBorda: true),
            ),
          if (restantes > 0)
            Positioned(
              left: cabem * (raio * 2 - sobreposicao),
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: theme.colorScheme.surfaceContainerLowest, width: 2),
                ),
                child: CircleAvatar(
                  radius: raio,
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  child: Text(
                    "+$restantes",
                    style: TextStyle(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontSize: raio * 0.62,
                      fontWeight: FontWeight.w700,
                      height: 1,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
