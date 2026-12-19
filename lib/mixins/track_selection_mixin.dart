import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_wave_player/components/edit_track_bottom_sheet.dart';
import 'package:music_wave_player/components/music_track_tile.dart';
import 'package:music_wave_player/components/pick_playlist_dialog.dart';
import 'package:music_wave_player/components/rating_bottom_sheet.dart';
import 'package:music_wave_player/components/selection_action_bar.dart';
import 'package:music_wave_player/data/playlist_database.dart';
import 'package:music_wave_player/models/music_track.dart';
import 'package:music_wave_player/providers/indexing_notifier.dart';
import 'package:music_wave_player/providers/queue_notifier.dart';
import 'package:music_wave_player/services/favorites_service.dart';

String _musicas(int n, {String suffix = ''}) =>
    '$n música${n == 1 ? '' : 's'}${suffix.isEmpty ? '' : ' $suffix${n == 1 ? '' : 's'}'}';

/// Seleção múltipla e ações por música compartilhadas pelas listas de
/// músicas (aba Músicas, pesquisa, artista, álbum e playlist), para todas
/// terem o mesmo comportamento e as mesmas opções.
mixin TrackSelectionMixin<T extends ConsumerStatefulWidget>
    on ConsumerState<T> {
  final Set<int> selectedIds = {};

  /// Todas as músicas selecionadas já estão nos favoritos.
  bool allSelectedFavorite = false;

  bool get isSelecting => selectedIds.isNotEmpty;

  /// Chamado depois de ocultar músicas, para telas que mantêm uma lista
  /// local remover os itens ocultados.
  void onTracksHidden(List<int> ids) {}

  void toggleSelection(int id) {
    setState(() {
      if (!selectedIds.remove(id)) selectedIds.add(id);
    });
    unawaited(_refreshFavoriteState());
  }

  void clearSelection() {
    setState(() {
      selectedIds.clear();
      allSelectedFavorite = false;
    });
  }

  Future<void> _refreshFavoriteState() async {
    final ids = selectedIds.toList();
    var allFavorite = false;
    if (ids.isNotEmpty) {
      final playlistId = await FavoritesService.getSavedId();
      final playlist = playlistId == null
          ? null
          : await PlaylistDatabase.instance.readPlaylist(playlistId);
      final favorites = playlist?.trackIds.toSet() ?? const <int>{};
      allFavorite = ids.every(favorites.contains);
    }
    // Descarta a resposta se a seleção mudou durante a consulta.
    if (!mounted ||
        ids.length != selectedIds.length ||
        !selectedIds.containsAll(ids)) {
      return;
    }
    setState(() => allSelectedFavorite = allFavorite);
  }

  void showSnack(
    String message, {
    bool highlight = false,
    Duration duration = const Duration(seconds: 4),
  }) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        duration: duration,
        backgroundColor: highlight
            ? Theme.of(context).colorScheme.primary
            : null,
      ),
    );
  }

  void showQueueSnack(String message) =>
      showSnack(message, duration: const Duration(seconds: 2));

  // ── Ações em lote ─────────────────────────────────────────────────────────

  Future<void> addTracksToPlaylist(List<int> trackIds) async {
    final playlists = await PlaylistDatabase.instance.readAllPlaylists();
    if (!mounted) return;

    final playlistId = await PickPlaylistDialog.show(
      context,
      playlists: playlists,
    );
    if (playlistId == null) return;

    await PlaylistDatabase.instance.addTracks(playlistId, trackIds);
    showSnack(
      trackIds.length == 1
          ? 'Música adicionada à playlist!'
          : 'Músicas adicionadas à playlist!',
      highlight: true,
    );
  }

  Future<void> addSelectedToPlaylist() async {
    final ids = selectedIds.toList();
    clearSelection();
    await addTracksToPlaylist(ids);
  }

  /// Favorita as selecionadas; se todas já são favoritas, remove-as.
  Future<void> favoriteSelected() async {
    final ids = selectedIds.toList();
    final removing = allSelectedFavorite;
    clearSelection();
    final playlistId = await FavoritesService.ensurePlaylist();
    if (removing) {
      for (final id in ids) {
        await PlaylistDatabase.instance.removeTrack(playlistId, id);
      }
      showSnack('${_musicas(ids.length, suffix: 'removida')} dos favoritos.');
      return;
    }
    await PlaylistDatabase.instance.addTracks(playlistId, ids);
    showSnack(
      '${_musicas(ids.length, suffix: 'adicionada')} aos favoritos!',
      highlight: true,
    );
  }

  Future<void> hideSelected() async {
    final ids = selectedIds.toList();
    clearSelection();
    await ref.read(indexingNotifierProvider.notifier).hideTracks(ids);
    if (mounted) onTracksHidden(ids);
    showSnack('${_musicas(ids.length, suffix: 'ocultada')}.');
  }

  // ── Ações por música ──────────────────────────────────────────────────────

  Future<void> hideTrack(MusicTrack track) async {
    await ref.read(indexingNotifierProvider.notifier).hideTracks([track.id!]);
    if (mounted) onTracksHidden([track.id!]);
    showSnack('Música ocultada.');
  }

  void insertNext(MusicTrack track) {
    ref.read(queueNotifierProvider.notifier).insertAfterCurrent([track.id!]);
    showQueueSnack('Música adicionada após a atual');
  }

  void addToEnd(MusicTrack track) {
    ref.read(queueNotifierProvider.notifier).addToEnd([track.id!]);
    showQueueSnack('Música adicionada ao final da fila');
  }

  Future<void> recalculateSilence(MusicTrack track) async {
    await ref
        .read(indexingNotifierProvider.notifier)
        .clearTrackEffectiveEnd(track.id!);
    showSnack('Será reanalisada na próxima reprodução.');
  }

  // ── Widgets ───────────────────────────────────────────────────────────────

  /// Item de música com seleção e o menu de opções completo.
  /// [onRemoveFromPlaylist] só deve ser informado dentro de playlists.
  Widget buildTrackTile(
    MusicTrack track, {
    required VoidCallback onTap,
    bool isCurrentTrack = false,
    String? subtitle,
    String? trailingInfo,
    VoidCallback? onRemoveFromPlaylist,
  }) {
    return MusicTrackTile(
      track: track,
      isSelecting: isSelecting,
      isSelected: selectedIds.contains(track.id),
      isCurrentTrack: isCurrentTrack,
      subtitle: subtitle,
      trailingInfo: trailingInfo,
      onTap: onTap,
      onToggleSelection: () => toggleSelection(track.id!),
      onEdit: () => EditTrackBottomSheet.show(context, track: track),
      onRate: () => RatingBottomSheet.show(context, track: track),
      onAddToPlaylist: () => addTracksToPlaylist([track.id!]),
      onInsertNext: () => insertNext(track),
      onAddToEnd: () => addToEnd(track),
      onHide: () => hideTrack(track),
      onRecalculateSilence: () => recalculateSilence(track),
      onRemoveFromPlaylist: onRemoveFromPlaylist,
    );
  }

  /// Barra de ações da seleção, ou null quando nada está selecionado.
  Widget? buildSelectionBar({VoidCallback? onRemove}) {
    if (!isSelecting) return null;
    return SelectionActionBar(
      selectedCount: selectedIds.length,
      isFavorite: allSelectedFavorite,
      onClear: clearSelection,
      onHide: hideSelected,
      onFavorite: favoriteSelected,
      onAddToPlaylist: addSelectedToPlaylist,
      onRemove: onRemove,
    );
  }

  /// Faz o "voltar" cancelar a seleção antes de sair da tela.
  Widget wrapSelectionPop({required Widget child}) {
    return PopScope(
      canPop: !isSelecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) clearSelection();
      },
      child: child,
    );
  }
}
