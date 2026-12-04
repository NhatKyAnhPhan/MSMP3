import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../data/track.dart';
import 'audio_handler.dart';

/// Bridge giữa audio handler (chạy độc lập với UI) và widget tree.
class PlaybackController extends ChangeNotifier {
  PlaybackController(this.handler) {
    _stateSub = handler.playbackState.listen((value) {
      _state = value;
      notifyListeners();
    });
    _itemSub = handler.mediaItem.listen((value) {
      _mediaItem = value;
      notifyListeners();
    });
    _queueSub = handler.queue.listen((value) {
      _queue = value;
      notifyListeners();
    });
    _positionSub = handler.positionStream.listen((value) {
      _position = value;
      notifyListeners();
    });
    _durationSub = handler.durationStream.listen((value) {
      _duration = value;
      notifyListeners();
    });
    _shuffleSub = handler.shuffleStream.listen((value) {
      _shuffle = value;
      notifyListeners();
    });
    _loopSub = handler.loopStream.listen((value) {
      _loopMode = value;
      notifyListeners();
    });
  }

  final AppAudioHandler handler;

  late final StreamSubscription<PlaybackState> _stateSub;
  late final StreamSubscription<MediaItem?> _itemSub;
  late final StreamSubscription<List<MediaItem>> _queueSub;
  late final StreamSubscription<Duration> _positionSub;
  late final StreamSubscription<Duration?> _durationSub;
  late final StreamSubscription<bool> _shuffleSub;
  late final StreamSubscription<LoopMode> _loopSub;

  PlaybackState _state = PlaybackState();
  MediaItem? _mediaItem;
  List<MediaItem> _queue = const [];
  Duration _position = Duration.zero;
  Duration? _duration;
  bool _shuffle = false;
  LoopMode _loopMode = LoopMode.off;

  PlaybackState get state => _state;
  MediaItem? get mediaItem => _mediaItem;
  List<MediaItem> get queue => _queue;
  Duration get position => _position;
  Duration? get duration => _duration;
  bool get isPlaying => _state.playing;
  bool get shuffle => _shuffle;
  LoopMode get loopMode => _loopMode;
  bool get hasTrack => _mediaItem != null;
  String? get currentId => _mediaItem?.id;

  Future<void> playCollection(List<Track> tracks, int index) =>
      handler.playCollection(tracks, index);

  Future<void> playTrack(Track track, [List<Track>? collection]) =>
      handler.playTrack(track, collection);

  Future<void> togglePlay() => isPlaying ? handler.pause() : handler.play();

  Future<void> skipNext() => handler.skipToNext();

  Future<void> skipPrevious() => handler.skipToPrevious();

  Future<void> seek(Duration position) => handler.seek(position);

  Future<void> toggleShuffle() => handler.setShuffleMode(
        _shuffle ? AudioServiceShuffleMode.none : AudioServiceShuffleMode.all,
      );

  Future<void> cycleRepeat() {
    final next = switch (_loopMode) {
      LoopMode.off => AudioServiceRepeatMode.all,
      LoopMode.all => AudioServiceRepeatMode.one,
      LoopMode.one => AudioServiceRepeatMode.none,
    };
    return handler.setRepeatMode(next);
  }

  @override
  void dispose() {
    unawaited(_stateSub.cancel());
    unawaited(_itemSub.cancel());
    unawaited(_queueSub.cancel());
    unawaited(_positionSub.cancel());
    unawaited(_durationSub.cancel());
    unawaited(_shuffleSub.cancel());
    unawaited(_loopSub.cancel());
    super.dispose();
  }
}
