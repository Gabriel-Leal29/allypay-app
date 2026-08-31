import 'package:flutter/material.dart';

enum AcaoFoto { camera, galeria, remover }

class AcoesFotoSheet extends StatelessWidget {
  const AcoesFotoSheet({super.key, required this.temFoto});

  final bool temFoto;

  static Future<AcaoFoto?> mostrar(
    BuildContext context, {
    required bool temFoto,
  }) {
    return showModalBottomSheet<AcaoFoto>(
      context: context,
      builder: (context) => AcoesFotoSheet(temFoto: temFoto),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: theme.colorScheme.outlineVariant,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Tirar foto'),
            onTap: () => Navigator.pop(context, AcaoFoto.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Escolher da galeria'),
            onTap: () => Navigator.pop(context, AcaoFoto.galeria),
          ),
          if (temFoto)
            ListTile(
              leading: Icon(
                Icons.delete_outline,
                color: theme.colorScheme.error,
              ),
              title: Text(
                'Remover foto',
                style: TextStyle(color: theme.colorScheme.error),
              ),
              onTap: () => Navigator.pop(context, AcaoFoto.remover),
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
