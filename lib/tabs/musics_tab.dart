import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_wave_player/components/music_track_tile.dart';
import 'package:music_wave_player/mixins/track_selection_mixin.dart';
import 'package:music_wave_player/models/music_track.dart';
import 'package:music_wave_player/providers/current_track_provider.dart';

class MusicsTab extends ConsumerStatefulWidget {
  final List<MusicTrack> tracks;
  final Future<void> Function(int) onTrackTap;

  const MusicsTab({super.key, required this.tracks, required this.onTrackTap});

  @override
  ConsumerState<MusicsTab> createState() => _MusicsTabState();
}

class _MusicsTabState extends ConsumerState<MusicsTab>
    with TrackSelectionMixin<MusicsTab> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _scrollToCurrentTrack(),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  // Deixa a música tocando no topo da tela ao abrir a aba, sem precisar
  // medir o layout — usa MusicTrackTile.itemExtent, que é a altura fixa do
  // item.
  void _scrollToCurrentTrack() {
    if (!_scrollController.hasClients) return;

    final currentTrackId = ref.read(currentTrackProvider)?.id;
    if (currentTrackId == null) return;

    final index = widget.tracks.indexWhere((t) => t.id == currentTrackId);
    if (index < 0) return;

    final target = index * MusicTrackTile.itemExtent;

    _scrollController.animateTo(
      target.clamp(0.0, _scrollController.position.maxScrollExtent),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentTrackId = ref.watch(currentTrackProvider)?.id;
    final selectionBar = buildSelectionBar();

    return Stack(
      children: [
        ListView.builder(
          controller: _scrollController,
          // 150 ≈ altura do mini player + menu flutuantes (library_screen.dart),
          // pra última música não ficar permanentemente escondida atrás deles.
          padding: EdgeInsets.only(bottom: isSelecting ? 220 : 150),
          itemCount: widget.tracks.length,
          itemExtent: MusicTrackTile.itemExtent,
          itemBuilder: (context, index) {
            final track = widget.tracks[index];
            return buildTrackTile(
              track,
              isCurrentTrack: track.id == currentTrackId,
              onTap: () => widget.onTrackTap(track.id!),
            );
          },
        ),
        if (selectionBar != null)
          Positioned(left: 0, right: 0, bottom: 150, child: selectionBar),
      ],
    );
  }
}
