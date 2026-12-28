import '../mushaf/mushaf_index.dart';
import 'recitation_plan.dart';
import 'reciters.dart';

/// An ayah's file for one [step], by [reciter].
class RecitationClip {
  const RecitationClip({
    required this.step,
    required this.reciter,
    required this.surahAr,
    required this.surahEn,
    this.skipped,
  });

  final RecitationStep step;
  final Reciter reciter;
  final String surahAr;
  final String surahEn;

  /// An ayah passed over before this one: [reciter] has no sound file of it.
  final AyahRef? skipped;
}

enum RecitationProblem { ayahUnavailable, offline }

/// What the player is doing now.
class RecitationAudioState {
  const RecitationAudioState({
    this.clip,
    this.playing = false,
    this.loading = false,
    this.position = Duration.zero,
    this.duration,
    this.ended = false,
    this.problem,
  });

  final RecitationClip? clip;
  final bool playing;

  /// Starting, or waiting for the network.
  final bool loading;
  final Duration position;
  final Duration? duration;

  /// The last clip finished.
  final bool ended;

  /// Playing stopped at [clip].
  final RecitationProblem? problem;
}

/// From the lock screen or the headset.
enum RecitationCommand { play, pause, next, previous, stop }

/// Plays ayah files one after the other without a gap.
abstract interface class RecitationAudio {
  Stream<RecitationAudioState> get states;

  Stream<RecitationCommand> get commands;

  /// Starts [clip] in place of what was playing, then whatever [next] gives
  /// after each clip, a few of them loaded ahead.
  Future<void> open(
    RecitationClip clip, {
    required RecitationClip? Function(RecitationClip clip) next,
    Duration position,
  });

  /// Asks for the clips after the current one again.
  Future<void> requeue();

  Future<void> play();

  Future<void> pause();

  /// Ends the playing and its lock screen controls.
  Future<void> stop();

  Future<void> setSpeed(double speed);
}
