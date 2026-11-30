import 'package:flutter/material.dart';

/// Menu da AppBar das telas de detalhe: "Tocar a seguir" e "Adicionar à
/// fila". Com [onPlay] ganha também "Tocar playlist" no topo.
class CollectionActionsMenu extends StatelessWidget {
  final VoidCallback onInsertNext;
  final VoidCallback onAddToEnd;
  final VoidCallback? onPlay;
  final Color? iconColor;

  const CollectionActionsMenu({
    super.key,
    required this.onInsertNext,
    required this.onAddToEnd,
    this.onPlay,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: iconColor == null ? null : Icon(Icons.more_vert, color: iconColor),
      onSelected: (value) {
        if (value == 'play') {
          onPlay?.call();
        } else if (value == 'insert_next') {
          onInsertNext();
        } else if (value == 'add_end') {
          onAddToEnd();
        }
      },
      itemBuilder: (_) => [
        if (onPlay != null)
          const PopupMenuItem(
            value: 'play',
            child: Row(
              children: [
                Icon(Icons.play_arrow_outlined),
                SizedBox(width: 12),
                Text('Tocar playlist'),
              ],
            ),
          ),
        const PopupMenuItem(
          value: 'insert_next',
          child: Row(
            children: [
              Icon(Icons.queue_play_next_outlined),
              SizedBox(width: 12),
              Text('Tocar a seguir'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'add_end',
          child: Row(
            children: [
              Icon(Icons.add_to_queue_outlined),
              SizedBox(width: 12),
              Text('Adicionar à fila'),
            ],
          ),
        ),
      ],
    );
  }
}
