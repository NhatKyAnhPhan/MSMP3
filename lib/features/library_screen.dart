import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../audio/playback_controller.dart';
import '../core/app_theme.dart';
import '../core/utils.dart';
import '../data/library_repository.dart';
import '../data/track.dart';
import '../widgets/album_art.dart';
import 'import_sheet.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  int _filter = 0;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<LibraryRepository>();
    final controller = context.watch<PlaybackController>();

    var tracks = switch (_filter) {
      1 => repo.favorites,
      2 => repo.recent,
      _ => repo.tracks,
    };
    if (_filter == 0) {
      tracks = [...tracks]
        ..sort((a, b) => (b.addedMs ?? 0).compareTo(a.addedMs ?? 0));
    }
    if (_query.isNotEmpty) {
      final q = _query.toLowerCase();
      tracks = tracks
          .where((t) =>
              t.title.toLowerCase().contains(q) ||
              t.artist.toLowerCase().contains(q) ||
              t.album.toLowerCase().contains(q))
          .toList();
    }

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Kho nhạc',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                      ),
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Thêm nhạc',
                    onPressed: () => showImportSheet(context),
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${repo.tracks.length} bài · ${repo.favorites.length} yêu thích',
                style: const TextStyle(color: kTextMuted, fontSize: 13),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value.trim()),
                decoration: const InputDecoration(
                  hintText: 'Tìm bài hát, nghệ sĩ, album...',
                  prefixIcon: Icon(Icons.search_rounded, size: 20),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  _filterChip(0, 'Tất cả'),
                  _filterChip(1, 'Yêu thích'),
                  _filterChip(2, 'Nghe gần đây'),
                ],
              ),
              const SizedBox(height: 14),
              Expanded(
                child: tracks.isEmpty
                    ? _emptyState(repo.tracks.isEmpty)
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 130),
                        itemCount: tracks.length,
                        itemBuilder: (context, index) => _trackTile(
                          context,
                          tracks[index],
                          tracks,
                          controller,
                          repo,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filterChip(int value, String label) {
    return ChoiceChip(
      label: Text(label),
      selected: _filter == value,
      onSelected: (selected) {
        if (selected) setState(() => _filter = value);
      },
    );
  }

  Widget _emptyState(bool libraryEmpty) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppTheme.accentGradient,
              ),
              child: const Icon(Icons.library_music_rounded,
                  size: 42, color: Colors.white),
            ),
            const SizedBox(height: 20),
            Text(
              libraryEmpty ? 'Kho nhạc còn trống' : 'Không tìm thấy bài hát',
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              libraryEmpty
                  ? 'Thêm file từ máy hoặc dán link để bắt đầu nghe.'
                  : 'Thử từ khoá khác.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: kTextMuted, fontSize: 13),
            ),
            if (libraryEmpty) ...[
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () => showImportSheet(context),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Thêm nhạc'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _trackTile(
    BuildContext context,
    Track track,
    List<Track> allTracks,
    PlaybackController controller,
    LibraryRepository repo,
  ) {
    final active = controller.currentId == track.id;
    final duration = track.durationMs == null
        ? '--:--'
        : formatDuration(Duration(milliseconds: track.durationMs!));

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: active ? kSurfaceAlt : kSurface,
        borderRadius: BorderRadius.circular(14),
        border: active
            ? Border.all(color: kAccent.withValues(alpha: 0.55), width: 1)
            : null,
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        leading: Hero(
          tag: 'art-${track.id}',
          child: AlbumArt(
            title: track.title,
            artworkPath: track.artworkPath,
            size: 50,
          ),
        ),
        title: Text(
          track.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: active ? kAccent : Colors.white,
          ),
        ),
        subtitle: Text(
          track.artist.isEmpty ? 'Nghệ sĩ chưa rõ' : track.artist,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12, color: kTextMuted),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(duration, style: const TextStyle(fontSize: 11, color: kTextMuted)),
            IconButton(
              tooltip: track.isFavorite ? 'Bỏ yêu thích' : 'Yêu thích',
              icon: Icon(
                track.isFavorite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                size: 19,
                color: track.isFavorite ? kAccentPink : kTextMuted,
              ),
              onPressed: () => repo.toggleFavorite(track.id),
            ),
            PopupMenuButton<String>(
              color: kSurfaceAlt,
              icon: const Icon(Icons.more_vert_rounded, size: 19),
              onSelected: (value) async {
                if (value == 'remove') {
                  await repo.removeTrack(track.id);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Đã xoá khỏi kho')),
                  );
                } else if (value == 'removeFile') {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (dialogContext) => AlertDialog(
                      backgroundColor: kSurface,
                      title: const Text('Xoá cả file?'),
                      content: Text('Xoá "${track.title}" khỏi kho và xoá file '
                          'trên thiết bị. Không thể hoàn tác.'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dialogContext, false),
                          child: const Text('Huỷ'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(dialogContext, true),
                          child: const Text('Xoá'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) await repo.removeTrack(track.id, deleteFile: true);
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'remove', child: Text('Xoá khỏi kho')),
                if (track.isLocal)
                  const PopupMenuItem(
                    value: 'removeFile',
                    child: Text('Xoá cả file'),
                  ),
              ],
            ),
          ],
        ),
        onTap: () => controller.playTrack(track, allTracks),
      ),
    );
  }
}
