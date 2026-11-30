import 'package:flutter/material.dart';

/// Cabeçalho das telas de artista e álbum: imagem ([leading], já com o
/// frame editável se for o caso), título, subtítulo opcional, linha de
/// informações e botão de play em [trailing].
class EntityHeader extends StatelessWidget {
  final Widget leading;
  final String title;
  final String? subtitle;
  final String info;
  final Widget? trailing;

  const EntityHeader({
    super.key,
    required this.leading,
    required this.title,
    required this.info,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          leading,
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: TextStyle(color: colorScheme.onSurfaceVariant),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  info,
                  style: TextStyle(color: colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
