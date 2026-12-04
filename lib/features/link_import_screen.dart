import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';

import '../audio/playback_controller.dart';
import '../core/app_config.dart';
import '../core/app_theme.dart';
import '../core/utils.dart';
import '../data/library_repository.dart';
import '../services/api_client.dart';
import 'settings_screen.dart';

class LinkImportScreen extends StatefulWidget {
  const LinkImportScreen({super.key});

  @override
  State<LinkImportScreen> createState() => _LinkImportScreenState();
}

class _LinkImportScreenState extends State<LinkImportScreen> {
  final TextEditingController _urlController = TextEditingController();

  bool _busy = false;
  String _status = '';
  double? _progress;
  String? _error;
  ResolvedTrack? _resolved;

  static const List<String> _sources = [
    'YouTube',
    'TikTok',
    'Facebook',
    'Instagram',
  ];

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!AppConfig.allowLinkImport) {
      return Scaffold(
        appBar: AppBar(title: const Text('Thêm từ link')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_outline_rounded, size: 56, color: kTextMuted),
                SizedBox(height: 16),
                Text(
                  'Tính năng này chỉ có trong bản Cá nhân',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 8),
                Text(
                  'Bản Store dùng nguồn nhạc hợp pháp và không tải nội dung '
                  'từ mạng xã hội.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: kTextMuted),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Thêm từ link'),
        actions: [
          IconButton(
            tooltip: 'Cài đặt API',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const SettingsScreen(),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 140),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Dán link bài hát',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _urlController,
                enabled: !_busy,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  hintText: 'https://...',
                  prefixIcon: Icon(Icons.link_rounded, size: 20),
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _sources
                    .map((source) => Chip(label: Text(source)))
                    .toList(),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : _playNow,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Nghe ngay'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _busy ? null : _download,
                      icon: const Icon(Icons.download_rounded),
                      label: const Text('Tải vào kho'),
                    ),
                  ),
                ],
              ),
              if (_busy || _status.isNotEmpty) ...[
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: kSurface,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (_busy)
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          if (_busy) const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _status,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                      if (_progress != null) ...[
                        const SizedBox(height: 10),
                        LinearProgressIndicator(value: _progress),
                      ],
                    ],
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: const TextStyle(color: Colors.redAccent, fontSize: 13),
                ),
              ],
              if (_resolved != null) ...[
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: kSurfaceAlt,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_resolved!.title,
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(_resolved!.artist,
                          style: const TextStyle(
                              fontSize: 12, color: kTextMuted)),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 28),
              const Text(
                'Lưu ý',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              const Text(
                'YouTube ổn định nhất. Facebook và Instagram thường cần '
                'cookie đăng nhập và extractor có thể hỏng khi trang web đổi. '
                'Chỉ dùng cho nội dung bạn có quyền tải.',
                style: TextStyle(fontSize: 12, color: kTextMuted, height: 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  ApiClient _client(LibraryRepository repo) => ApiClient(
        baseUrl: repo.apiBaseUrl,
        token: repo.apiToken,
      );

  Future<ResolvedTrack> _ensureResolved(LibraryRepository repo) async {
    final cached = _resolved;
    if (cached != null && cached.sourceUrl == _urlController.text.trim()) {
      return cached;
    }
    final url = _urlController.text.trim();
    if (url.isEmpty) throw const ApiException('Nhập link trước đã.');
    setState(() {
      _busy = true;
      _error = null;
      _status = 'Đang phân tích link...';
      _progress = null;
    });
    final result = await _client(repo).resolve(url);
    if (!mounted) return result;
    setState(() {
      _resolved = result;
      _busy = false;
      _status = 'Sẵn sàng: ${result.title}';
    });
    return result;
  }

  Future<void> _playNow() async {
    final repo = context.read<LibraryRepository>();
    final controller = context.read<PlaybackController>();
    try {
      final result = await _ensureResolved(repo);
      if (!mounted) return;
      final track = repo.remoteTrack(
        url: result.streamUrl,
        title: result.title,
        artist: result.artist,
        sourceUrl: result.sourceUrl,
        duration: result.duration,
        artworkUrl: result.thumbnailUrl,
      );
      await controller.playCollection([track, ...repo.tracks], 0);
    } catch (e) {
      _fail(e);
    }
  }

  Future<void> _download() async {
    final repo = context.read<LibraryRepository>();
    final controller = context.read<PlaybackController>();
    try {
      final result = await _ensureResolved(repo);
      if (!mounted) return;

      setState(() {
        _busy = true;
        _status = 'Đang tải về kho...';
        _progress = 0;
      });

      final api = _client(repo);
      String name = sanitizeFileName('${result.title} - ${result.artist}.mp3');
      var target = p.join(repo.musicDir.path, name);
      var counter = 1;
      while (File(target).existsSync()) {
        target = p.join(
          repo.musicDir.path,
          '${p.basenameWithoutExtension(name)}_$counter.mp3',
        );
        counter++;
      }

      await api.downloadToFile(
        result.downloadUrl,
        target,
        onProgress: (received, total) {
          if (!mounted || total <= 0) return;
          setState(() => _progress = (received / total).clamp(0.0, 1.0));
        },
      );

      String? artworkPath;
      if (result.thumbnailUrl != null && result.thumbnailUrl!.isNotEmpty) {
        try {
          final artTarget = p.join(repo.musicDir.path, '${result.id}.jpg');
          await api.downloadToFile(result.thumbnailUrl!, artTarget);
          artworkPath = artTarget;
        } catch (_) {
          // Ảnh bìa là tuỳ chọn, không làm hỏng quá trình tải nhạc.
        }
      }

      final track = await repo.importLocalFile(
        target,
        title: result.title,
        artist: result.artist,
        copy: false,
      );
      await repo.updateTrackMeta(
        track.id,
        artworkPath: artworkPath,
        durationMs: result.duration?.inMilliseconds,
      );

      if (!mounted) return;
      setState(() {
        _busy = false;
        _progress = 1;
        _status = 'Đã lưu "${result.title}" vào kho';
      });
      await controller.playTrack(track, repo.tracks);
    } catch (e) {
      _fail(e);
    }
  }

  void _fail(Object error) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _progress = null;
      _error = error.toString();
      _status = '';
    });
  }
}
