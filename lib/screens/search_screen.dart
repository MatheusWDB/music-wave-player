import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_wave_player/components/search_results_list.dart';
import 'package:music_wave_player/data/playlist_database.dart';
import 'package:music_wave_player/mixins/track_selection_mixin.dart';
import 'package:music_wave_player/models/music_track.dart';
import 'package:music_wave_player/models/playlist.dart';
import 'package:music_wave_player/providers/current_track_provider.dart';
import 'package:music_wave_player/providers/indexing_notifier.dart';
import 'package:music_wave_player/providers/playback_notifier.dart';
import 'package:music_wave_player/screens/album_detail_screen.dart';
import 'package:music_wave_player/screens/artist_detail_screen.dart';
import 'package:music_wave_player/screens/full_player_screen.dart';
import 'package:music_wave_player/screens/playlist_detail_screen.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen>
    with TrackSelectionMixin<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  List<Playlist> _playlists = [];
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loadPlaylists();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadPlaylists() async {
    final playlists = await PlaylistDatabase.instance.readAllPlaylists();
    if (mounted) setState(() => _playlists = playlists);
  }

  void _onQueryChanged(String value) {
    setState(() {
      _query = value.trim().toLowerCase();
      // A seleção só vale pros resultados que o usuário está vendo.
      selectedIds.clear();
      allSelectedFavorite = false;
    });
  }

  List<String> _splitArtists(String artist) {
    return artist
        .split(';')
        .map((a) => a.trim())
        .where((a) => a.isNotEmpty)
        .toList();
  }

  // ── Filtros ───────────────────────────────────────────────────────────────

  List<MusicTrack> _matchingTracks(List<MusicTrack> all) {
    if (_query.isEmpty) return [];
    return all.where((t) {
      final artistMatch = _splitArtists(
        t.artist,
      ).any((a) => a.toLowerCase().contains(_query));
      return t.title.toLowerCase().contains(_query) ||
          artistMatch ||
          t.album.toLowerCase().contains(_query);
    }).toList();
  }

  Map<String, List<MusicTrack>> _matchingArtists(List<MusicTrack> all) {
    if (_query.isEmpty) return {};
    final Map<String, List<MusicTrack>> grouped = {};
    for (final track in all) {
      for (final artist in _splitArtists(track.artist)) {
        if (artist.toLowerCase().contains(_query)) {
          grouped.putIfAbsent(artist, () => []).add(track);
        }
      }
    }
    return grouped;
  }

  Map<String, List<MusicTrack>> _matchingAlbums(List<MusicTrack> all) {
    if (_query.isEmpty) return {};
    final Map<String, List<MusicTrack>> grouped = {};
    for (final track in all) {
      if (track.album.toLowerCase().contains(_query)) {
        grouped.putIfAbsent(track.album, () => []).add(track);
      }
    }
    return grouped;
  }

  List<Playlist> _matchingPlaylists() {
    if (_query.isEmpty) return [];
    return _playlists
        .where((p) => p.name.toLowerCase().contains(_query))
        .toList();
  }

  // ── Ações ─────────────────────────────────────────────────────────────────

  // O teclado cobriria a barra de seleção, que fica na base da tela.
  @override
  void toggleSelection(int id) {
    FocusScope.of(context).unfocus();
    super.toggleSelection(id);
  }

  // Os destinos substituem a pesquisa na pilha: ao voltar, o usuário cai na
  // tela de onde abriu a pesquisa.
  Future<void> _openTrack(MusicTrack track, List<MusicTrack> allTracks) async {
    final navigator = Navigator.of(context);
    await ref
        .read(playbackNotifierProvider.notifier)
        .playTrack(track.id!, indexedTracks: allTracks, trackPath: track.path);
    if (!mounted) return;
    navigator.pushReplacement(
      MaterialPageRoute(
        builder: (_) => FullPlayerScreen(initialTrackId: track.id),
      ),
    );
  }

  void _openArtist(String artist, List<MusicTrack> tracks) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ArtistDetailScreen(artist: artist, tracks: tracks),
      ),
    );
  }

  void _openAlbum(String album, List<MusicTrack> tracks) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => AlbumDetailScreen(album: album, tracks: tracks),
      ),
    );
  }

  void _openPlaylist(Playlist playlist) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => PlaylistDetailScreen(playlist: playlist),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final currentTrackId = ref.watch(currentTrackProvider)?.id;
    final allTracks =
        ref.watch(indexingNotifierProvider).valueOrNull?.indexedTracks ??
        const <MusicTrack>[];

    final tracks = _matchingTracks(allTracks);
    final artists = _matchingArtists(allTracks);
    final albums = _matchingAlbums(allTracks);
    final playlists = _matchingPlaylists();

    final hasResults =
        tracks.isNotEmpty ||
        artists.isNotEmpty ||
        albums.isNotEmpty ||
        playlists.isNotEmpty;

    final scaffold = Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _controller,
          autofocus: true,
          onChanged: _onQueryChanged,
          style: TextStyle(color: colorScheme.onSurface),
          decoration: InputDecoration(
            hintText: 'Buscar músicas, artistas, álbuns...',
            hintStyle: TextStyle(color: colorScheme.onSurfaceVariant),
            border: InputBorder.none,
            suffixIcon: _query.isNotEmpty
                ? IconButton(
                    icon: Icon(
                      Icons.clear,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    onPressed: () {
                      _controller.clear();
                      _onQueryChanged('');
                    },
                  )
                : null,
          ),
        ),
      ),
      body: _query.isEmpty
          ? Center(
              child: Text(
                'Digite para buscar',
                style: TextStyle(color: colorScheme.onSurfaceVariant),
              ),
            )
          : !hasResults
          ? Center(
              child: Text(
                'Nenhum resultado para "$_query"',
                style: TextStyle(color: colorScheme.onSurfaceVariant),
              ),
            )
          : SearchResultsList(
              tracks: tracks,
              artists: artists,
              albums: albums,
              playlists: playlists,
              trackTileBuilder: (track) => buildTrackTile(
                track,
                isCurrentTrack: track.id == currentTrackId,
                subtitle: '${track.artist} · ${track.album}',
                onTap: () => _openTrack(track, allTracks),
              ),
              onArtistTap: _openArtist,
              onAlbumTap: _openAlbum,
              onPlaylistTap: _openPlaylist,
            ),
      bottomNavigationBar: buildSelectionBar(),
    );

    return wrapSelectionPop(child: scaffold);
  }
}
