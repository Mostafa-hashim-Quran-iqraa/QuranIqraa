import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../app/store.dart';
import '../mushaf/mushaf_index.dart';
import 'recitation_audio.dart';
import 'recitation_plan.dart';
import 'reciters.dart';

/// Something to tell the reader once.
class RecitationNotice {
  RecitationNotice(this.problem, this.ayah);

  final RecitationProblem problem;
  final AyahRef ayah;
}

class RecitationState {
  const RecitationState({
    required this.reciter,
    this.speed = 1,
    this.repeat = const RepeatSettings(),
    this.step,
    this.playing = false,
    this.loading = false,
    this.position = Duration.zero,
    this.duration,
    this.notice,
  });

  final Reciter reciter;
  final double speed;
  final RepeatSettings repeat;

  /// Null when nothing was started, or it finished.
  final RecitationStep? step;
  final bool playing;
  final bool loading;

  /// In the ayah's own file.
  final Duration position;
  final Duration? duration;
  final RecitationNotice? notice;

  RecitationState copyWith({
    Reciter? reciter,
    double? speed,
    RepeatSettings? repeat,
    RecitationStep? step,
    bool? playing,
    bool? loading,
    Duration? position,
    Duration? duration,
    RecitationNotice? notice,
  }) => RecitationState(
    reciter: reciter ?? this.reciter,
    speed: speed ?? this.speed,
    repeat: repeat ?? this.repeat,
    step: step ?? this.step,
    playing: playing ?? this.playing,
    loading: loading ?? this.loading,
    position: position ?? this.position,
    duration: duration,
    notice: notice ?? this.notice,
  );

  /// Nothing playing, the choices as they are.
  RecitationState idle() => RecitationState(
    reciter: reciter,
    speed: speed,
    repeat: repeat,
    notice: notice,
  );
}

/// The audio player. It lives as long as the app: closing the panel or
/// leaving the Mushaf does not stop it.
class RecitationCubit extends Cubit<RecitationState> {
  RecitationCubit(this._store, {required this._audio}) : super(_read(_store)) {
    _states = _audio.states.listen(_onAudio);
    _commands = _audio.commands.listen(_onCommand);
    unawaited(_audio.setSpeed(state.speed));
  }

  static const _key = 'recitation';
  final Store _store;
  final RecitationAudio _audio;

  late final StreamSubscription<RecitationAudioState> _states;
  late final StreamSubscription<RecitationCommand> _commands;

  RecitationPlan? _plan;
  RecitationClip? _playing;

  /// The playing stopped by itself, or never began: it has to be opened
  /// again to go on.
  bool _closed = true;

  static RecitationState _read(Store store) {
    final json = store.read(_key);
    final saved = json is Map ? json : const <String, Object?>{};
    return RecitationState(
      reciter:
          reciters.where((r) => r.id == saved['reciter']).firstOrNull ??
          reciters.first,
      speed:
          recitationSpeeds.where((s) => s == saved['speed']).firstOrNull ?? 1,
    );
  }

  void _save() =>
      _store.write(_key, {'reciter': state.reciter.id, 'speed': state.speed});

  /// The play button on [page]: from its first ayah, or from the range's
  /// start. A pause goes on where it was, unless the reader has turned to
  /// another page since.
  void play(MushafIndex index, int page) {
    final step = state.step;
    if (step != null &&
        (state.repeat.hasRange || index.pageOf(step.ayah) == page)) {
      resume();
      return;
    }
    playFrom(index, state.repeat.from ?? index.firstAyahOf(page));
  }

  /// A range that [ayah] is not in ends: the reader asked for this ayah.
  void playFrom(MushafIndex index, AyahRef ayah) {
    var repeat = state.repeat;
    if (!repeat.plan(index, ayah).contains(ayah)) {
      repeat = RepeatSettings(
        repeatAyah: repeat.repeatAyah,
        ayahTimes: repeat.ayahTimes,
        goOn: repeat.goOn,
      );
      emit(state.copyWith(repeat: repeat));
    }
    final plan = _plan = repeat.plan(index, ayah);
    _open(plan.start(ayah));
  }

  /// [ayah] once, and nothing after it. The repeat settings stay for the next
  /// playing.
  void playOnly(MushafIndex index, AyahRef ayah) {
    _plan = RecitationPlan(index: index, from: ayah, to: ayah);
    _open(RecitationStep(ayah));
  }

  void resume() {
    final step = state.step;
    if (step == null || state.playing) return;
    if (_closed) {
      _open(step, position: state.position);
    } else {
      emit(state.copyWith(playing: true, duration: state.duration));
      unawaited(_audio.play());
    }
  }

  void pause() {
    if (!state.playing) return;
    emit(state.copyWith(playing: false, duration: state.duration));
    unawaited(_audio.pause());
  }

  void stop() {
    _reset();
    emit(state.idle());
  }

  bool get hasPreviousAyah => switch (state.step) {
    final step? =>
      _plan?.previousAyah(step) != null || _beforeStart(step) != null,
    null => false,
  };

  /// Without a range, the ayah that playing began from is no limit.
  AyahRef? _beforeStart(RecitationStep step) =>
      state.repeat.hasRange ? null : _plan?.index.before(step.ayah);

  bool get hasNextAyah => switch (state.step) {
    final step? => _plan?.nextAyah(step) != null,
    null => false,
  };

  void nextAyah() {
    final step = state.step;
    if (step == null) return;
    if (_plan?.nextAyah(step) case final next?) _open(next);
  }

  void previousAyah() {
    final step = state.step;
    if (step == null) return;
    if (_plan?.previousAyah(step) case final previous?) {
      _open(previous);
    } else if (_beforeStart(step) case final ayah?) {
      playFrom(_plan!.index, ayah);
    }
  }

  void selectSpeed(double speed) {
    if (speed == state.speed) return;
    emit(state.copyWith(speed: speed, duration: state.duration));
    unawaited(_audio.setSpeed(speed));
    _save();
  }

  /// The same ayah goes on with the new reciter.
  void selectReciter(Reciter reciter) {
    if (reciter == state.reciter) return;
    final step = state.step;
    final playing = state.playing;
    emit(state.copyWith(reciter: reciter, position: Duration.zero));
    _save();
    if (step == null) return;
    if (playing) {
      _open(step);
    } else {
      _closed = true;
      unawaited(_audio.stop());
    }
  }

  /// False when the range's end comes before its start.
  bool applyRepeat(MushafIndex index, RepeatSettings repeat) {
    if (!repeat.isValid) return false;
    emit(state.copyWith(repeat: repeat, duration: state.duration));
    final step = state.step;
    if (step == null) return true;
    final plan = _plan = repeat.plan(index, step.ayah);
    if (plan.contains(step.ayah)) {
      // It counts from now.
      emit(
        state.copyWith(
          step: RecitationStep(step.ayah, basmala: step.basmala),
          duration: state.duration,
        ),
      );
      if (!_closed) unawaited(_audio.requeue());
    } else if (state.playing) {
      _open(plan.start(plan.from));
    } else {
      _closed = true;
      unawaited(_audio.stop());
      emit(
        state.copyWith(step: plan.start(plan.from), position: Duration.zero),
      );
    }
    return true;
  }

  void _open(RecitationStep step, {Duration position = Duration.zero}) {
    _closed = false;
    emit(
      state.copyWith(
        step: step,
        playing: true,
        loading: true,
        position: position,
      ),
    );
    unawaited(_audio.open(_clip(step), next: _following, position: position));
  }

  /// The clip after [clip]. The one playing goes by [state], as applying the
  /// repeat settings starts its count again.
  RecitationClip? _following(RecitationClip clip) {
    final step = identical(clip, _playing)
        ? state.step ?? clip.step
        : clip.step;
    final next = _plan?.after(step);
    return next == null ? null : _clip(next, clip.reciter);
  }

  RecitationClip _clip(RecitationStep step, [Reciter? reciter]) {
    final surah = _plan?.index.surah(step.ayah.surah);
    return RecitationClip(
      step: step,
      reciter: reciter ?? state.reciter,
      surahAr: surah?.nameAr ?? '',
      surahEn: surah?.nameEn ?? '',
    );
  }

  void _onAudio(RecitationAudioState audio) {
    final clip = audio.clip;
    if (_closed || clip == null) return;
    if (audio.ended) {
      _reset();
      emit(state.idle());
      return;
    }
    final step = identical(clip, _playing)
        ? state.step ?? clip.step
        : clip.step;
    _playing = clip;
    final problem = audio.problem;
    if (problem != null) {
      _closed = true;
      unawaited(_audio.stop());
    }
    emit(
      state.copyWith(
        step: step,
        playing: problem == null && audio.playing,
        loading: problem == null && audio.loading,
        position: audio.position,
        duration: audio.duration,
        notice: problem == null ? null : RecitationNotice(problem, step.file),
      ),
    );
  }

  void _onCommand(RecitationCommand command) => switch (command) {
    RecitationCommand.play => resume(),
    RecitationCommand.pause => pause(),
    RecitationCommand.next => nextAyah(),
    RecitationCommand.previous => previousAyah(),
    RecitationCommand.stop => stop(),
  };

  void _reset() {
    _closed = true;
    _plan = null;
    _playing = null;
    unawaited(_audio.stop());
  }

  @override
  Future<void> close() async {
    await _states.cancel();
    await _commands.cancel();
    await _audio.stop();
    return super.close();
  }
}
