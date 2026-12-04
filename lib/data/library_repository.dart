import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/app_config.dart';
import '../core/utils.dart';
import 'track.dart';

/// Kho nhạc lưu dưới dạng JSON + các file âm thanh trong thư mục riêng của app.
/// Cách này nhẹ, không cần SQLite, chạy giống nhau trên Android và Windows.
class LibraryRepository extends ChangeNotifier {
  late Directory supportDir;
  late Directory musicDir;
  late File _libraryFile;
  late File _settingsFile;

  final List<Track> _tracks = [];
  String _apiBaseUrl = AppConfig.defaultApiBaseUrl;
  String _apiToken = '';

  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    supportDir = await getApplicationSupportDirectory();
    musicDir = Directory(p.join(supportDir.path, 'music'));
    await musicDir.create(recursive: true);
    _libraryFile = File(p.join(supportDir.path, 'library.json'));
    _settingsFile = File(p.join(supportDir.path, 'settings.json'));

    await _loadTracks();
    await _loadSettings();
    _ready = true;
    notifyListeners();
  }

  List<Track> get tracks => List.unmodifiable(_tracks);
  String get apiBaseUrl => _apiBaseUrl;
  String get apiToken => _apiToken;

  bool get isEmpty => _tracks.isEmpty;

  Track? findById(String id) {
    for (final track in _tracks) {
      if (track.id == id) return track;
    }
    return null;
  }

  Track? findByPath(String path, {required bool isLocal}) {
    final id = Track.idForPath(path, isLocal);
    return findById(id);
  }

  List<Track> get favorites =>
      _tracks.where((t) => t.isFavorite).toList(growable: false);

  List<Track> get recent {
    final list = _tracks.where((t) => t.lastPlayedMs != null).toList();
    list.sort((a, b) => (b.lastPlayedMs ?? 0).compareTo(a.lastPlayedMs ?? 0));
    return List.unmodifiable(list.take(12));
  }

  Future<void> _loadTracks() async {
    if (!_libraryFile.existsSync()) return;
    try {
      final decoded = jsonDecode(await _libraryFile.readAsString());
      final items = decoded is Map ? decoded['tracks'] : decoded;
      if (items is List) {
        _tracks
          ..clear()
          ..addAll(items
              .whereType<Map>()
              .map((e) => Track.fromJson(Map<String, dynamic>.from(e))));
      }
    } catch (e) {
      debugPrint('Không đọc được library.json: $e');
      // Sao lưu file hỏng để không mất dữ liệu.
      try {
        await _libraryFile.copy('${_libraryFile.path}.broken');
      } catch (_) {}
    }
  }

  Future<void> _loadSettings() async {
    if (!_settingsFile.existsSync()) return;
    try {
      final decoded = jsonDecode(await _settingsFile.readAsString());
      if (decoded is Map) {
        _apiBaseUrl = (decoded['apiBaseUrl'] as String?) ?? _apiBaseUrl;
        _apiToken = (decoded['apiToken'] as String?) ?? _apiToken;
      }
    } catch (e) {
      debugPrint('Không đọc được settings.json: $e');
    }
  }

  Future<void> _persist() async {
    try {
      await _libraryFile.writeAsString(
        jsonEncode({'tracks': _tracks.map((t) => t.toJson()).toList()}),
        flush: true,
      );
    } catch (e) {
      debugPrint('Không lưu được library.json: $e');
    }
  }

  Future<void> _persistSettings() async {
    try {
      await _settingsFile.writeAsString(
        jsonEncode({'apiBaseUrl': _apiBaseUrl, 'apiToken': _apiToken}),
        flush: true,
      );
    } catch (e) {
      debugPrint('Không lưu được settings.json: $e');
    }
  }

  /// Copy file người dùng chọn vào thư mục của app rồi đăng ký vào kho.
  Future<Track> importLocalFile(
    String sourcePath, {
    String? title,
    String? artist,
    bool copy = true,
  }) async {
    final fileName = sanitizeFileName(p.basename(sourcePath));
    var targetPath = p.join(musicDir.path, fileName);

    if (copy) {
      var counter = 1;
      final ext = p.extension(fileName);
      final stem = p.basenameWithoutExtension(fileName);
      while (File(targetPath).existsSync()) {
        targetPath = p.join(musicDir.path, '${stem}_$counter$ext');
        counter++;
      }
      final source = File(sourcePath);
      if (!source.existsSync()) {
        throw FileSystemException('File không tồn tại', sourcePath);
      }
      await source.copy(targetPath);
    }

    final existing = findByPath(targetPath, isLocal: true);
    if (existing != null) return existing;

    final now = DateTime.now().millisecondsSinceEpoch;
    final track = Track(
      id: Track.idForPath(targetPath, true),
      title: title ?? titleFromFileName(fileName),
      artist: artist ?? artistFromFileName(fileName),
      path: targetPath,
      isLocal: true,
      addedMs: now,
    );
    _tracks.add(track);
    await _persist();
    notifyListeners();
    return track;
  }

  Future<Track> addTrack(Track track) async {
    final existing = findById(track.id);
    if (existing != null) return existing;
    final item = track.addedMs == null
        ? track.copyWith(addedMs: DateTime.now().millisecondsSinceEpoch)
        : track;
    _tracks.add(item);
    await _persist();
    notifyListeners();
    return item;
  }

  Future<void> removeTrack(String id, {bool deleteFile = false}) async {
    final index = _tracks.indexWhere((t) => t.id == id);
    if (index < 0) return;
    final track = _tracks.removeAt(index);
    if (deleteFile && track.isLocal) {
      try {
        final file = File(track.path);
        if (file.existsSync()) await file.delete();
      } catch (e) {
        debugPrint('Không xoá được file: $e');
      }
    }
    await _persist();
    notifyListeners();
  }

  Future<void> updateTrackMeta(
    String id, {
    String? artworkPath,
    int? durationMs,
  }) async {
    final index = _tracks.indexWhere((t) => t.id == id);
    if (index < 0) return;
    _tracks[index] = _tracks[index].copyWith(
      artworkPath: artworkPath ?? _tracks[index].artworkPath,
      durationMs: durationMs ?? _tracks[index].durationMs,
    );
    await _persist();
    notifyListeners();
  }

  Future<void> toggleFavorite(String id) async {
    final index = _tracks.indexWhere((t) => t.id == id);
    if (index < 0) return;
    final track = _tracks[index];
    _tracks[index] = track.copyWith(isFavorite: !track.isFavorite);
    await _persist();
    notifyListeners();
  }

  Future<void> markPlayed(String id) async {
    final index = _tracks.indexWhere((t) => t.id == id);
    if (index < 0) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    // Chỉ ghi file khi đã nghe ít nhất 10 giây trước đó,
    // tránh ghi đĩa liên tục trong lúc phát.
    final previous = _tracks[index].lastPlayedMs ?? 0;
    if (now - previous < 10 * 1000) return;
    _tracks[index] = _tracks[index].copyWith(lastPlayedMs: now);
    await _persist();
    notifyListeners();
  }

  Future<void> setApiBaseUrl(String url) async {
    var value = url.trim();
    while (value.endsWith('/')) {
      value = value.substring(0, value.length - 1);
    }
    _apiBaseUrl = value.isEmpty ? AppConfig.defaultApiBaseUrl : value;
    await _persistSettings();
    notifyListeners();
  }

  Future<void> setApiToken(String token) async {
    _apiToken = token.trim();
    await _persistSettings();
    notifyListeners();
  }

  /// Dùng cho màn hình "Nghe ngay": tạo track remote không lưu file.
  Track remoteTrack({
    required String url,
    required String title,
    required String artist,
    required String sourceUrl,
    Duration? duration,
    String? artworkUrl,
  }) {
    return Track(
      id: Track.idForPath(url, false),
      title: title,
      artist: artist,
      path: url,
      isLocal: false,
      durationMs: duration?.inMilliseconds,
      artworkPath: artworkUrl,
      sourceUrl: sourceUrl,
      addedMs: DateTime.now().millisecondsSinceEpoch,
    );
  }
}
