import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';

import 'ayah_files.dart';
import 'interruptions.dart';
import 'recitation_audio.dart';

/// The names the lock screen shows, in the app's language.
typedef RecitationLabels = ({String title, String reciter, String channel});

/// Plays the ayah files with just_audio, and shows the playing on the lock
/// screen with audio_service. Unplugged headphones pause it, and it stays
/// paused until the reader plays it again. For other sounds see
/// [Interruptions].
class JustRecitationAudio implements RecitationAudio {
  JustRecitationAudio({required this._files, required this._labels});

  /// The current clip and the ones loaded ahead of it.
  static const _loaded = 4;

  /// just_audio's code for a load that another one cut short.
  static const _interrupted = 10000000;

  final AyahFiles _files;
  final RecitationLabels Function(RecitationClip) _labels;

  /// At once, so none of a clip's states comes after another one's opening.
  final _states = StreamController<RecitationAudioState>.broadcast(sync: true);
  final _commands = StreamController<RecitationCommand>.broadcast();

  final _interruptions = Interruptions();
  AudioPlayer? _player;
  _LockScreen? _lockScreen;
  Future<AudioPlayer>? _starting;

  /// In step with the player's list.
  final _clips = <RecitationClip>[];
  RecitationClip? Function(RecitationClip clip)? _next;

  /// Changes with each [open]; what an older one started is dropped.
  int _opening = 0;
  bool _ready = false;

  /// Paused while it was still opening.
  bool _paused = false;
  RecitationProblem? _problem;
  double _speed = 1;

  /// Changes to the player's list run one after the other.
  Future<void> _queue = Future.value();

  @override
  Stream<RecitationAudioState> get states => _states.stream;

  @override
  Stream<RecitationCommand> get commands => _commands.stream;

  Future<AudioPlayer> _start(RecitationClip clip) =>
      _starting ??= _create(clip);

  Future<AudioPlayer> _create(RecitationClip clip) async {
    final session = await AudioSession.instance;
    await session.configure(recitationSession);
    _lockScreen = await AudioService.init(
      builder: () => _LockScreen(_commands.add),
      config: AudioServiceConfig(
        androidNotificationChannelId: 'recitation',
        androidNotificationChannelName: _labels(clip).channel,
        androidNotificationIcon: 'drawable/ic_notification',
        // Or the system ends the service a minute after a pause, and the player
        // is gone from the notifications. `PlayerRest.kt` lets the phone sleep.
        androidStopForegroundOnPause: false,
      ),
    );
    // [Interruptions] answers: by itself the player goes on after a call.
    final player = _player = AudioPlayer(handleInterruptions: false);
    session.becomingNoisyEventStream.listen((_) => unawaited(pause()));
    session.interruptionEventStream.listen((event) {
      switch (_interruptions.on(event, playing: player.playing)) {
        case InterruptionAnswer.lower:
          unawaited(player.setVolume(0.4));
        case InterruptionAnswer.restore:
          unawaited(player.setVolume(1));
        case InterruptionAnswer.pause:
          unawaited(_pause());
        case InterruptionAnswer.resume:
          unawaited(player.setVolume(1));
          unawaited(play());
      }
    });
    player.playerStateStream.listen((_) => _changed());
    player.currentIndexStream.listen((_) {
      _changed();
      _fill();
    });
    player.durationStream.listen((_) => _changed());
    player.positionStream.listen((_) => _changed());
    player.errorStream.listen((error) {
      // An [open] that cuts another one short comes here as an error too,
      // and [open] hears of its own.
      if (_ready && error.code != _interrupted) unawaited(_fail(_opening));
    });
    return player;
  }

  int get _at => _ready ? _player?.currentIndex ?? 0 : 0;

  RecitationClip? get _clip =>
      _clips.isEmpty ? null : _clips[_at.clamp(0, _clips.length - 1)];

  Uri _uri(RecitationClip clip) => _files.find(clip.reciter, clip.step.file);

  AudioSource _source(RecitationClip clip) => AudioSource.uri(_uri(clip));

  @override
  Future<void> open(
    RecitationClip clip, {
    required RecitationClip? Function(RecitationClip clip) next,
    Duration position = Duration.zero,
  }) async {
    _next = next;
    _interruptions.forget();
    final opening = ++_opening;
    _paused = false;
    _ready = false;
    _problem = null;
    _clips.clear();
    // The ones ahead go with it: added later, they could be late for a
    // short ayah.
    for (
      RecitationClip? c = clip;
      c != null && _clips.length < _loaded;
      c = next(c)
    ) {
      _clips.add(c);
    }
    _states.add(
      RecitationAudioState(
        clip: clip,
        playing: true,
        loading: true,
        position: position,
      ),
    );
    final player = await _start(clip);
    if (opening != _opening) return;
    try {
      final loaded = player.setAudioSources([
        for (final c in _clips) _source(c),
      ], initialPosition: position);
      unawaited(player.setSpeed(_speed));
      if (!_paused) unawaited(player.play());
      await loaded;
    } on PlayerInterruptedException {
      return;
    } on Exception {
      return _fail(opening, position: position);
    }
    if (opening != _opening) return;
    _ready = true;
    _changed();
    _fill();
  }

  /// Keeps [_loaded] clips from the current one on.
  void _fill() => _change((player) async {
    while (_clips.length - (player.currentIndex ?? 0) < _loaded) {
      final following = _next?.call(_clips.last);
      if (following == null) return;
      _clips.add(following);
      await player.addAudioSource(_source(following));
    }
  });

  @override
  Future<void> requeue() {
    _change((player) async {
      final first = (player.currentIndex ?? 0) + 1;
      if (first >= _clips.length) return;
      final last = _clips.length;
      _clips.removeRange(first, last);
      await player.removeAudioSourceRange(first, last);
    });
    // What follows goes by the current clip, not the last one loaded.
    _fill();
    return _queue;
  }

  void _change(Future<void> Function(AudioPlayer player) change) {
    final opening = _opening;
    _queue = _queue.then((_) async {
      final player = _player;
      if (player == null || !_ready || opening != _opening) return;
      try {
        await change(player);
      } on Exception {
        // The player says so itself when it gets to the clip.
      }
    });
  }

  void _changed() {
    final player = _player;
    final clip = _clip;
    if (player == null || clip == null || !_ready || _problem != null) return;
    final ended = player.processingState == ProcessingState.completed;
    final state = RecitationAudioState(
      clip: clip,
      playing: player.playing && !ended,
      loading:
          player.processingState == ProcessingState.loading ||
          player.processingState == ProcessingState.buffering,
      position: player.position,
      duration: player.duration,
      ended: ended,
    );
    if (!ended) _lockScreen?.show(state, _labels(clip), _speed);
    _states.add(state);
  }

  Future<void> _fail(int opening, {Duration? position}) async {
    if (opening != _opening || _problem != null) return;
    final player = _player!;
    final at = position ?? player.position;
    final current = _at.clamp(0, _clips.length - 1);
    // Stops taking the player's own states.
    _problem = RecitationProblem.offline;
    unawaited(player.pause());

    // The player may fail on the clip it loads ahead while it is still at
    // the one before.
    var index = current;
    var found = await _check(_uri(_clips[index]));
    if (opening != _opening) return;
    if (found == null && index + 1 < _clips.length) {
      final ahead = await _check(_uri(_clips[index + 1]));
      if (opening != _opening) return;
      if (ahead != null) {
        found = ahead;
        index++;
      }
    }
    // There, and still it does not play: the file is broken.
    final problem = _problem = found ?? RecitationProblem.ayahUnavailable;
    final state = RecitationAudioState(
      clip: _clips[index],
      position: index == current ? at : Duration.zero,
      problem: problem,
    );
    _lockScreen?.show(state, _labels(_clips[index]), _speed);
    _states.add(state);
  }

  /// Null when the file is there.
  static Future<RecitationProblem?> _check(Uri uri) async {
    if (uri.isScheme('file')) return null;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    try {
      final request = await client.headUrl(uri);
      final response = await request.close().timeout(
        const Duration(seconds: 5),
      );
      return switch (response.statusCode) {
        >= 500 => RecitationProblem.offline,
        >= 400 => RecitationProblem.ayahUnavailable,
        _ => null,
      };
    } on Exception {
      return RecitationProblem.offline;
    } finally {
      client.close(force: true);
    }
  }

  @override
  Future<void> play() async {
    _interruptions.forget();
    _paused = false;
    unawaited(_player?.play());
  }

  @override
  Future<void> pause() {
    _interruptions.forget();
    return _pause();
  }

  Future<void> _pause() async {
    _paused = true;
    await _player?.pause();
  }

  @override
  Future<void> stop() async {
    _interruptions.forget();
    _opening++;
    _ready = false;
    _clips.clear();
    _lockScreen?.hide();
    await _player?.stop();
  }

  @override
  Future<void> setSpeed(double speed) async {
    _speed = speed;
    await _player?.setSpeed(speed);
  }
}

class _LockScreen extends BaseAudioHandler {
  _LockScreen(this._send);

  final void Function(RecitationCommand command) _send;

  void show(RecitationAudioState state, RecitationLabels labels, double speed) {
    final item = MediaItem(
      id: '${state.clip!.reciter.id} ${state.clip!.step}',
      title: labels.title,
      artist: labels.reciter,
      duration: state.duration,
      artUri: switch (state.clip!.reciter.image) {
        final image? => Uri.parse(image),
        null => null,
      },
    );
    final shown = mediaItem.value;
    if (shown?.id != item.id || shown?.duration != item.duration) {
      mediaItem.add(item);
    }
    final processing = state.loading
        ? AudioProcessingState.buffering
        : AudioProcessingState.ready;
    final last = playbackState.value;
    // The system counts the time by itself between two changes.
    final drift = (last.position - state.position).abs();
    if (last.playing == state.playing &&
        last.processingState == processing &&
        last.speed == speed &&
        drift < const Duration(milliseconds: 700)) {
      return;
    }
    playbackState.add(
      PlaybackState(
        controls: [
          MediaControl.skipToPrevious,
          if (state.playing) MediaControl.pause else MediaControl.play,
          MediaControl.skipToNext,
        ],
        androidCompactActionIndices: const [0, 1, 2],
        processingState: processing,
        playing: state.playing,
        updatePosition: state.position,
        speed: speed,
      ),
    );
  }

  void hide() => playbackState.add(PlaybackState());

  @override
  Future<void> play() async => _send(RecitationCommand.play);

  @override
  Future<void> pause() async => _send(RecitationCommand.pause);

  @override
  Future<void> stop() async => _send(RecitationCommand.stop);

  @override
  Future<void> skipToNext() async => _send(RecitationCommand.next);

  @override
  Future<void> skipToPrevious() async => _send(RecitationCommand.previous);
}
