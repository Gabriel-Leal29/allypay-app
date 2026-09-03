import 'package:flutter/material.dart';

import 'package:allypay_app/model/auth/usuario.dart';
import 'package:allypay_app/widgets/perfil/avatar_perfil.dart';

class CabecalhoPerfil extends StatelessWidget {
  const CabecalhoPerfil({
    super.key,
    required this.usuario,
    this.enviandoFoto = false,
    this.aoTocarNaFoto,
  });

  final Usuario? usuario;
  final bool enviandoFoto;

  /// Tocar no avatar abre as ações da foto — o mesmo que o item da lista faz.
  final VoidCallback? aoTocarNaFoto;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: [
        InkWell(
          onTap: aoTocarNaFoto,
          customBorder: const CircleBorder(),
          child: Stack(
            alignment: Alignment.bottomRight,
            children: [
              AvatarPerfil(
                usuario: usuario,
                raio: 44,
                carregando: enviandoFoto,
              ),
              if (aoTocarNaFoto != null && !enviandoFoto)
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: theme.colorScheme.surface,
                      width: 2,
                    ),
                  ),
                  child: Icon(
                    Icons.photo_camera,
                    size: 14,
                    color: theme.colorScheme.onPrimary,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          usuario?.nome ?? '—',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          usuario?.email ?? '',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
