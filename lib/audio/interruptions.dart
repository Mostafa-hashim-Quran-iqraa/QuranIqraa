import 'package:audio_session/audio_session.dart';

/// Not [AudioSessionConfiguration.speech] as it is: with it Android asks for a
/// pause at the sound of every notification.
final recitationSession = const AudioSessionConfiguration.speech().copyWith(
  androidWillPauseWhenDucked: false,
);

enum InterruptionAnswer { lower, restore, pause, resume }

/// What the recitation does when another sound comes. One that may play over it
/// lowers it. One that wants silence pauses it, and it goes on by itself when
/// that was short, as a notification's is. After a call it stays paused until
/// the reader plays it.
class Interruptions {
  Interruptions({DateTime Function()? now}) : _now = now ?? DateTime.now;

  static const _short = Duration(seconds: 20);

  final DateTime Function() _now;

  /// When the sound that paused it came.
  DateTime? _since;

  InterruptionAnswer on(AudioInterruptionEvent event, {required bool playing}) {
    if (event.begin) {
      switch (event.type) {
        case AudioInterruptionType.duck:
          return InterruptionAnswer.lower;
        case AudioInterruptionType.pause:
          if (playing) _since = _now();
        // Another app plays from now on.
        case AudioInterruptionType.unknown:
          _since = null;
      }
      return InterruptionAnswer.pause;
    }
    final since = _since;
    _since = null;
    return event.type == AudioInterruptionType.pause &&
            since != null &&
            _now().difference(since) <= _short
        ? InterruptionAnswer.resume
        : InterruptionAnswer.restore;
  }

  /// The reader paused, played or stopped it meanwhile.
  void forget() => _since = null;
}
