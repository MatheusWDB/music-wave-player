import 'package:flutter/material.dart';

/// Barra flutuante de ações exibida quando há músicas selecionadas em uma
/// lista (modo de seleção múltipla). Fica ancorada na base da tela.
///
/// Em retrato falta largura pro texto "N selecionadas" e pro botão com
/// rótulo, então a contagem vira ícone + número e "Adicionar" vira só ícone.
class SelectionActionBar extends StatelessWidget {
  final int selectedCount;
  final VoidCallback onClear;
  final VoidCallback onHide;
  final VoidCallback onFavorite;

  /// Todas as selecionadas já são favoritas: o coração fica preenchido e
  /// o toque remove dos favoritos.
  final bool isFavorite;
  final VoidCallback onAddToPlaylist;

  /// Só informado dentro de playlists; mostra o botão de remover.
  final VoidCallback? onRemove;

  const SelectionActionBar({
    super.key,
    required this.selectedCount,
    required this.onClear,
    required this.onHide,
    required this.onFavorite,
    required this.isFavorite,
    required this.onAddToPlaylist,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final insets = MediaQuery.paddingOf(context);
    final compact = MediaQuery.orientationOf(context) == Orientation.portrait;
    final label = '$selectedCount selecionada${selectedCount == 1 ? '' : 's'}';
    final sideInset = compact ? 8.0 : 16.0;

    return Container(
      padding: EdgeInsets.fromLTRB(
        sideInset + insets.left,
        10,
        sideInset + insets.right,
        10 + insets.bottom,
      ),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onClear,
            icon: Icon(Icons.close, color: colorScheme.onSurfaceVariant),
            tooltip: 'Cancelar seleção',
          ),
          Expanded(
            child: compact
                ? Semantics(
                    label: label,
                    excludeSemantics: true,
                    child: Row(
                      children: [
                        Icon(
                          Icons.music_note,
                          size: 18,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            '$selectedCount',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  )
                : Text(label, overflow: TextOverflow.ellipsis),
          ),
          IconButton(
            onPressed: onHide,
            icon: const Icon(Icons.visibility_off_outlined),
            tooltip: 'Ocultar',
            color: colorScheme.onSurfaceVariant,
          ),
          if (onRemove != null)
            IconButton(
              onPressed: onRemove,
              icon: const Icon(Icons.remove_circle_outline),
              tooltip: 'Remover da playlist',
              color: colorScheme.onSurfaceVariant,
            ),
          IconButton(
            onPressed: onFavorite,
            icon: Icon(isFavorite ? Icons.favorite : Icons.favorite_border),
            tooltip: isFavorite ? 'Remover dos favoritos' : 'Favoritar',
            color: colorScheme.error,
          ),
          if (compact)
            IconButton(
              onPressed: onAddToPlaylist,
              icon: const Icon(Icons.playlist_add),
              tooltip: 'Adicionar à playlist',
              color: colorScheme.primary,
            )
          else
            TextButton.icon(
              onPressed: onAddToPlaylist,
              icon: const Icon(Icons.playlist_add),
              label: const Text('Adicionar'),
            ),
        ],
      ),
    );
  }
}
