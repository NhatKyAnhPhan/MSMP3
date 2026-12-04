import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../data/library_repository.dart';
import '../data/track.dart';

/// Một handler duy nhất cho toàn app. UI, notification, lock screen, tai nghe
/// và Android Auto đều đọc/chung trạng thái từ đây.
class AppAudioHandler extends BaseAudioHandler with QueueHandler, SeekHandler {
  AppAudioHandler(this._repository);

  final LibraryRepository _repository;
  final AudioPlayer _player = AudioPlayer();
  final List<Track> _queue = [];

  Future<void> init() async {
    final session = await AudioSession.instance;
    await session.configure(AudioSessionConfiguration.music());

    _player.playbackEventStream.listen(
      _broadcastState,
      onError: (Object error, StackTrace stack) {
        debugPrint('Audio playback error: $error\n$stack');
      },
    );

    _player.currentIndexStream.listen((index) {
      if (index == null || index < 0 || index >= _queue.length) return;
      final track = _queue[index];
      mediaItem.add(_toMediaItem(track, _player.duration));
      unawaited(_repository.markPlayed(track.id));
    });
  }

  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;
  Stream<bool> get shuffleStream => _player.shuffleModeEnabledStream;
  Stream<LoopMode> get loopStream => _player.loopModeStream;

  Track? get currentTrack {
    if (_queue.isEmpty) return null;
    final index = _player.currentIndex ?? 0;
    if (index < 0 || index >= _queue.length) return null;
    return _queue[index];
  }

  Future<void> playCollection(List<Track> tracks, int startIndex) async {
    if (tracks.isEmpty) return;
    var index = startIndex;
    if (index < 0) index = 0;
    if (index >= tracks.length) index = tracks.length - 1;

    _queue
      ..clear()
      ..addAll(tracks);

    await updateQueue(tracks.map((t) => _toMediaItem(t, null)).toList());

    await _player.setAudioSources(
      tracks.map(_audioSource).toList(growable: false),
      initialIndex: index,
      initialPosition: Duration.zero,
    );

    mediaItem.add(_toMediaItem(_queue[index], _player.duration));
    await _player.play();
  }

  Future<void> playTrack(Track track, List<Track>? collection) async {
    final list = collection ?? _repository.tracks;
    var index = list.indexWhere((t) => t.id == track.id);
    if (index < 0) {
      index = list.indexWhere((t) => t.path == track.path);
    }
    if (index < 0) {
      await playCollection([track, ...list], 0);
      return;
    }
    await playCollection(list, index);
  }

  AudioSource _audioSource(Track track) {
    if (track.isLocal) return AudioSource.file(track.path);
    return AudioSource.uri(Uri.parse(track.path));
  }

  MediaItem _toMediaItem(Track track, Duration? duration) {
    final art = track.artworkPath;
    Uri? artUri;
    if (art != null && art.isNotEmpty) {
      if (art.startsWith('http')) {
        artUri = Uri.tryParse(art);
      } else if (File(art).existsSync()) {
        artUri = Uri.file(art);
      }
    }

    return MediaItem(
      id: track.id,
      title: track.title,
      artist: track.artist.isEmpty ? 'Nghệ sĩ chưa rõ' : track.artist,
      album: track.album,
      duration: track.durationMs != null
          ? Duration(milliseconds: track.durationMs!)
          : duration,
      artUri: artUri,
    );
  }

  void _broadcastState(PlaybackEvent event) {
    final playing = _player.playing;
    playbackState.add(PlaybackState(
      controls: [
        MediaControl.rewind,
        if (playing) MediaControl.pause else MediaControl.play,
        MediaControl.fastForward,
        MediaControl.skipToNext,
      ],
      systemActions: const {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
        MediaAction.skipToNext,
        MediaAction.skipToPrevious,
      },
      androidCompactActionIndices: const [0, 1, 3],
      processingState: _mapProcessingState(_player.processingState),
      repeatMode: _mapLoopMode(_player.loopMode),
      shuffleMode: _player.shuffleModeEnabled
          ? AudioServiceShuffleMode.all
          : AudioServiceShuffleMode.none,
      playing: playing,
      updatePosition: _player.position,
      bufferedPosition: _player.bufferedPosition,
      speed: _player.speed,
      queueIndex: event.currentIndex ?? _player.currentIndex,
    ));
  }

  AudioProcessingState _mapProcessingState(ProcessingState state) {
    return switch (state) {
      ProcessingState.idle => AudioProcessingState.idle,
      ProcessingState.loading => AudioProcessingState.buffering,
      ProcessingState.buffering => AudioProcessingState.buffering,
      ProcessingState.ready => AudioProcessingState.ready,
      ProcessingState.completed => AudioProcessingState.completed,
    };
  }

  AudioServiceRepeatMode _mapLoopMode(LoopMode mode) {
    return switch (mode) {
      LoopMode.off => AudioServiceRepeatMode.none,
      LoopMode.all => AudioServiceRepeatMode.all,
      LoopMode.one => AudioServiceRepeatMode.one,
    };
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> stop() async {
    await _player.stop();
    await super.stop();
  }

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> skipToQueueItem(int index) async {
    if (index < 0 || index >= _queue.length) return;
    await _player.seek(Duration.zero, index: index);
    mediaItem.add(_toMediaItem(_queue[index], _player.duration));
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    await _player.setShuffleModeEnabled(
      shuffleMode == AudioServiceShuffleMode.all,
    );
    _broadcastState(_player.playbackEvent);
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    final loopMode = switch (repeatMode) {
      AudioServiceRepeatMode.none => LoopMode.off,
      AudioServiceRepeatMode.all => LoopMode.all,
      AudioServiceRepeatMode.one => LoopMode.one,
      AudioServiceRepeatMode.group => LoopMode.all,
    };
    await _player.setLoopMode(loopMode);
    _broadcastState(_player.playbackEvent);
  }

  Future<void> setVolume(double volume) => _player.setVolume(volume);

  Future<void> dispose() => _player.dispose();
}

/// Chạy foreground service và trả về handler đã khởi tạo.
Future<AppAudioHandler> initAudioHandler(LibraryRepository repository) async {
  final handler = await AudioService.init(
    builder: () => AppAudioHandler(repository),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.example.ms_mp3.audio',
      androidNotificationChannelName: 'MS MP3 phát nhạc',
      androidStopForegroundOnPause: false,
      androidResumeOnClick: true,
      fastForwardInterval: Duration(seconds: 15),
      rewindInterval: Duration(seconds: 15),
    ),
  );
  await handler.init();
  return handler;
}
