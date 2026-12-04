import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:provider/provider.dart';

import '../audio/playback_controller.dart';
import '../core/app_theme.dart';
import '../core/utils.dart';
import '../data/library_repository.dart';
import '../widgets/album_art.dart';

class PlayerScreen extends StatelessWidget {
  const PlayerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<PlaybackController>();
    final repo = context.watch<LibraryRepository>();
    final item = controller.mediaItem;

    final duration = controller.duration ??
        (item?.duration ?? Duration.zero);
    final maxMs = duration.inMilliseconds.toDouble();
    final safeMax = maxMs <= 0 ? 1.0 : maxMs;
    final positionMs = controller.position.inMilliseconds.toDouble();
    final value = positionMs.clamp(0.0, safeMax).toDouble();

    final currentTrack =
        item == null ? null : repo.findById(item.id);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF2A1B4D), kBg],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0, 0.55],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.expand_more_rounded, size: 30),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Expanded(
                      child: Text(
                        'Đang phát',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white70,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Danh sách phát',
                      icon: const Icon(Icons.queue_music_rounded, size: 24),
                      onPressed: () => _showQueue(context, controller),
                    ),
                  ],
                ),
                if (item == null)
                  const Expanded(
                    child: Center(
                      child: Text('Chưa có bài nào đang phát'),
                    ),
                  )
                else
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          const SizedBox(height: 18),
                          Hero(
                            tag: 'art-${item.id}',
                            child: AlbumArt(
                              title: item.title,
                              artworkPath: item.artUri?.toString(),
                              size: 250,
                              borderRadius: 26,
                            ),
                          ),
                          const SizedBox(height: 30),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 23,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.5,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      item.artist ?? '',
                                      style: const TextStyle(
                                          fontSize: 15, color: kTextMuted),
                                    ),
                                  ],
                                ),
                              ),
                              if (currentTrack != null)
                                IconButton(
                                  tooltip: currentTrack.isFavorite
                                      ? 'Bỏ yêu thích'
                                      : 'Yêu thích',
                                  icon: Icon(
                                    currentTrack.isFavorite
                                        ? Icons.favorite_rounded
                                        : Icons.favorite_border_rounded,
                                    color: currentTrack.isFavorite
                                        ? kAccentPink
                                        : kTextMuted,
                                    size: 27,
                                  ),
                                  onPressed: () =>
                                      repo.toggleFavorite(currentTrack.id),
                                ),
                            ],
                          ),
                          const SizedBox(height: 22),
                          Slider(
                            value: value,
                            max: safeMax,
                            onChanged: (v) =>
                                controller.seek(Duration(milliseconds: v.round())),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(formatDuration(controller.position),
                                    style: const TextStyle(
                                        fontSize: 12, color: kTextMuted)),
                                Text(
                                  maxMs <= 0
                                      ? '--:--'
                                      : '-${formatDuration(Duration(milliseconds: (duration.inMilliseconds - controller.position.inMilliseconds).clamp(0, duration.inMilliseconds)))}',
                                  style: const TextStyle(
                                      fontSize: 12, color: kTextMuted),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 26),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _controlButton(
                                icon: Icons.shuffle_rounded,
                                active: controller.shuffle,
                                onTap: () => controller.toggleShuffle(),
                              ),
                              _controlButton(
                                icon: Icons.skip_previous_rounded,
                                size: 34,
                                onTap: () => controller.skipPrevious(),
                              ),
                              GestureDetector(
                                onTap: () => controller.togglePlay(),
                                child: Container(
                                  width: 74,
                                  height: 74,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: AppTheme.accentGradient,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Color(0x558B5CF6),
                                        blurRadius: 22,
                                        offset: Offset(0, 8),
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    controller.isPlaying
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    size: 38,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              _controlButton(
                                icon: Icons.skip_next_rounded,
                                size: 34,
                                onTap: () => controller.skipNext(),
                              ),
                              _controlButton(
                                icon: _repeatIcon(controller.loopMode),
                                active: controller.loopMode != LoopMode.off,
                                onTap: () => controller.cycleRepeat(),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _repeatIcon(LoopMode mode) => mode == LoopMode.one
      ? Icons.repeat_one_rounded
      : Icons.repeat_rounded;

  Widget _controlButton({
    required IconData icon,
    required VoidCallback onTap,
    bool active = false,
    double size = 28,
  }) {
    return IconButton(
      tooltip: '',
      onPressed: onTap,
      icon: Icon(
        icon,
        size: size,
        color: active ? kAccent : Colors.white.withValues(alpha: 0.85),
      ),
    );
  }

  void _showQueue(BuildContext context, PlaybackController controller) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        maxChildSize: 0.9,
        minChildSize: 0.35,
        builder: (_, scrollController) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
              child: Row(
                children: [
                  const Text(
                    'Danh sách phát',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  Text('${controller.queue.length} bài',
                      style: const TextStyle(fontSize: 12, color: kTextMuted)),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                itemCount: controller.queue.length,
                itemBuilder: (_, index) {
                  final item = controller.queue[index];
                  final active = item.id == controller.currentId;
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor:
                          active ? kAccent : kSurfaceAlt,
                      radius: 17,
                      child: Text(
                        '${index + 1}',
                        style: const TextStyle(fontSize: 12, color: Colors.white),
                      ),
                    ),
                    title: Text(
                      item.title,
                      style: TextStyle(
                        fontSize: 14,
                        color: active ? kAccent : Colors.white,
                        fontWeight:
                            active ? FontWeight.w700 : FontWeight.normal,
                      ),
                    ),
                    subtitle: Text(item.artist ?? '',
                        style: const TextStyle(fontSize: 12, color: kTextMuted)),
                    onTap: () {
                      controller.handler.skipToQueueItem(index);
                      Navigator.pop(sheetContext);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
