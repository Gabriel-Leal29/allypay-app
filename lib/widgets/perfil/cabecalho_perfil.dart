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

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            InkWell(
              onTap: aoTocarNaFoto,
              customBorder: const CircleBorder(),
              child: AvatarPerfil(
                usuario: usuario,
                raio: 28,
                carregando: enviandoFoto,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    usuario?.nome ?? '—',
                    style: theme.textTheme.titleLarge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    usuario?.email ?? '',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
