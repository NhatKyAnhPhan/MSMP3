import 'dart:convert';

class Track {
  const Track({
    required this.id,
    required this.title,
    required this.artist,
    required this.path,
    this.album = '',
    this.isLocal = true,
    this.durationMs,
    this.artworkPath,
    this.sourceUrl,
    this.isFavorite = false,
    this.lastPlayedMs,
    this.addedMs,
  });

  final String id;
  final String title;
  final String artist;
  final String album;

  /// Đường dẫn tuyệt đối (file local) hoặc URL stream (từ server).
  final String path;
  final bool isLocal;
  final int? durationMs;
  final String? artworkPath;

  /// Link gốc từ mạng xã hội (chỉ có ở bản cá nhân).
  final String? sourceUrl;
  final bool isFavorite;
  final int? lastPlayedMs;
  final int? addedMs;

  String get key => id;

  Track copyWith({
    String? title,
    String? artist,
    String? album,
    String? path,
    bool? isLocal,
    int? durationMs,
    String? artworkPath,
    String? sourceUrl,
    bool? isFavorite,
    int? lastPlayedMs,
    int? addedMs,
  }) {
    return Track(
      id: id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      path: path ?? this.path,
      isLocal: isLocal ?? this.isLocal,
      durationMs: durationMs ?? this.durationMs,
      artworkPath: artworkPath ?? this.artworkPath,
      sourceUrl: sourceUrl ?? this.sourceUrl,
      isFavorite: isFavorite ?? this.isFavorite,
      lastPlayedMs: lastPlayedMs ?? this.lastPlayedMs,
      addedMs: addedMs ?? this.addedMs,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'artist': artist,
        'album': album,
        'path': path,
        'isLocal': isLocal,
        'durationMs': durationMs,
        'artworkPath': artworkPath,
        'sourceUrl': sourceUrl,
        'isFavorite': isFavorite,
        'lastPlayedMs': lastPlayedMs,
        'addedMs': addedMs,
      };

  factory Track.fromJson(Map<String, dynamic> json) {
    return Track(
      id: (json['id'] ?? json['path'] ?? '') as String,
      title: (json['title'] ?? 'Không tên') as String,
      artist: (json['artist'] ?? '') as String,
      album: (json['album'] ?? '') as String,
      path: (json['path'] ?? '') as String,
      isLocal: json['isLocal'] as bool? ?? true,
      durationMs: json['durationMs'] as int?,
      artworkPath: json['artworkPath'] as String?,
      sourceUrl: json['sourceUrl'] as String?,
      isFavorite: json['isFavorite'] as bool? ?? false,
      lastPlayedMs: json['lastPlayedMs'] as int?,
      addedMs: json['addedMs'] as int?,
    );
  }

  static String idForPath(String path, bool isLocal) =>
      '${isLocal ? 'local' : 'remote'}::$path';

  @override
  String toString() => jsonEncode(toJson());
}
