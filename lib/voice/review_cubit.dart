import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../app/store.dart';
import '../library/library.dart';
import '../library/mistake.dart';
import '../library/tajweed.dart';
import '../mushaf/mushaf_index.dart';
import '../mushaf/riwaya.dart';
import '../sdk/mushaf_sdk.dart';
import 'recitation_follower.dart';
import 'voice_ear.dart';
import 'voice_model_cubit.dart';

enum ReviewStage { off, opening, listening, finishing }

class ReviewState {
  const ReviewState({
    this.stage = ReviewStage.off,
    this.problem,
    this.hides = false,
    this.page = 1,
    this.reading,
    this.hidden = const {},
    this.mistakes = 0,
  });

  final ReviewStage stage;

  /// Why it ended by itself.
  final VoiceProblem? problem;

  /// Whether a word shows only after it is read.
  final bool hides;

  /// Where the reader is.
  final int page;

  /// The word being read, by [WordRef.location].
  final String? reading;

  /// The words not to show, on the pages near [page].
  final Set<String> hidden;

  /// Marked in this review, and not read right after.
  final int mistakes;

  bool get isOn => stage != ReviewStage.off;
}

/// Follows a reader on the Mushaf's pages with the microphone, and marks the
/// mistakes that are heard.
class ReviewCubit extends Cubit<ReviewState> {
  ReviewCubit({
    required this._ear,
    required this._library,
    required this._sdk,
    required this._store,
  }) : super(ReviewState(hides: _store.read(_hidesKey) == true));

  static const _hidesKey = 'review_hides';

  /// After the last word of a page the reader wants the next one, but is still
  /// saying the word.
  static const _turnAfter = Duration(milliseconds: 900);

  /// The microphone is not left open when nobody reads.
  static const _longestSilence = Duration(minutes: 3);

  final VoiceEar _ear;
  final LibraryCubit _library;
  final MushafSdk _sdk;
  final Store _store;

  StreamSubscription<VoiceEvent>? _events;
  Timer? _turning;
  Timer? _silence;
  late Riwaya _riwaya;
  late MushafIndex _index;

  final _words = <int, List<WordRef>>{};
  final _seen = <String>{};
  final _marked = <Mistake>[];

  void _set({
    ReviewStage? stage,
    VoiceProblem? problem,
    bool? hides,
    int? page,
    String? reading,
    bool moved = false,
  }) {
    if (isClosed) return;
    final on = (stage ?? state.stage) != ReviewStage.off;
    final hiding = hides ?? state.hides;
    final at = page ?? state.page;
    emit(
      ReviewState(
        stage: stage ?? state.stage,
        problem: problem,
        hides: hiding,
        page: at,
        reading: on ? (reading ?? (moved ? null : state.reading)) : null,
        hidden: {
          if (on && hiding)
            for (var p = at - 2; p <= at + 2; p++)
              for (final word in _words[p] ?? const <WordRef>[])
                if (!_seen.contains(word.location)) word.location,
        },
        mistakes: _marked.length,
      ),
    );
  }

  Future<void> _load(int page) => Future.wait([
    for (var p = page - 2; p <= page + 2; p++)
      if (p >= 1 && p <= mushafPages && !_words.containsKey(p))
        _sdk.words(_riwaya, p).then((words) => _words[p] = words),
  ]);

  /// Listens from the ayah [from], or from the start of [page].
  Future<void> start(
    VoiceModelFiles model, {
    required Riwaya riwaya,
    required MushafIndex index,
    required int page,
    AyahRef? from,
  }) async {
    if (state.isOn) return;
    _riwaya = riwaya;
    _index = index;
    _words.clear();
    _seen.clear();
    _marked.clear();
    _set(stage: ReviewStage.opening, page: page, moved: true);
    await _load(page);
    // Stopped, or the screen is gone.
    if (isClosed || state.stage != ReviewStage.opening) return;
    _set();
    _events = _ear
        .follow(model, from ?? index.firstAyahOf(page))
        .listen(_onEvent);
  }

  void _onEvent(VoiceEvent event) {
    switch (event) {
      case VoiceListening():
        _listenOn();
        _set(stage: ReviewStage.listening);
      case VoiceFollowed(:final step, :final last):
        step.read.forEach(_onRead);
        last ? _end() : _onReading(step.current);
      case VoiceFailed(:final problem):
        _end(problem);
      case VoiceHeard():
        break;
    }
  }

  void _listenOn() {
    _silence?.cancel();
    _silence = Timer(_longestSilence, finish);
  }

  void _onReading(ReadWord? word) {
    if (word == null || word.location == state.reading) return _set();
    _listenOn();
    _turning?.cancel();
    _seen.add(word.location);
    final page = _index.pageOf(word.ayah) ?? state.page;
    if (page != state.page) unawaited(_go(page));
    _set(page: page, reading: word.location);
    if (word.location == _words[page]?.lastOrNull?.location &&
        page < mushafPages) {
      _turning = Timer(_turnAfter, () {
        unawaited(_go(page + 1));
        _set(page: page + 1);
      });
    }
  }

  /// Gets the words near [page] when they are not here yet.
  Future<void> _go(int page) async {
    await _load(page);
    if (state.isOn) _set();
  }

  void _onRead(ReadWord read) {
    _seen.add(read.location);
    final numbering = _riwaya.numbering;
    // Read again, and right this time: also those of the reviews before.
    for (final mistake in _library.state.shelf(numbering).mistakes) {
      if (!mistake.needsReciting) continue;
      if (mistake.word.location != read.location) continue;
      if (read.mistakes.any(
        (m) => m.rule == mistake.rule.id && m.kind == mistake.kind?.id,
      )) {
        continue;
      }
      _marked.removeWhere(mistake.isSame);
      _library.correct(numbering, mistake, DateTime.now());
    }
    final page = _index.pageOf(read.ayah);
    final word = _words[page]
        ?.where((w) => w.location == read.location)
        .firstOrNull;
    if (page == null || word == null) return;
    for (final heard in read.mistakes) {
      final rule = TajweedRule.find(heard.rule);
      if (rule == null) continue;
      final mistake = Mistake(
        word: word,
        page: page,
        rule: rule,
        kind: rule.kind(heard.kind),
        date: DateTime.now(),
        automatic: true,
      );
      final known = _library.state
          .shelf(numbering)
          .mistakes
          .any((m) => m.isOpen && m.isSame(mistake));
      if (known) continue;
      _library.addMistake(numbering, mistake);
      _marked.add(mistake);
    }
  }

  /// The reader turned to [page] by hand.
  void moveTo(int page) {
    if (!state.isOn || page == state.page) return;
    _turning?.cancel();
    // The next page is followed into without this.
    final far = (page - state.page).abs() > 1;
    if (far) _ear.followFrom(_index.firstAyahOf(page));
    unawaited(_go(page));
    _set(page: page, moved: far);
  }

  void hide(bool on) {
    _store.write(_hidesKey, on);
    _set(hides: on);
  }

  /// For a reader who forgot: the first hidden word after the one being read.
  void showWord() {
    final words = _words[state.page] ?? const [];
    final at = words.indexWhere((w) => w.location == state.reading);
    final next = words
        .skip(at + 1)
        .followedBy(words)
        .where((w) => !_seen.contains(w.location))
        .firstOrNull;
    if (next == null) return;
    _seen.add(next.location);
    _set();
  }

  /// What was said last is still judged.
  void finish() {
    switch (state.stage) {
      case ReviewStage.listening:
        _turning?.cancel();
        _set(stage: ReviewStage.finishing);
        unawaited(_ear.finish());
      case ReviewStage.opening:
        stop();
      case ReviewStage.off || ReviewStage.finishing:
        break;
    }
  }

  /// At once.
  void stop() {
    if (state.isOn) _end();
  }

  void _end([VoiceProblem? problem]) {
    _turning?.cancel();
    _silence?.cancel();
    unawaited(_events?.cancel());
    _events = null;
    _set(stage: ReviewStage.off, problem: problem);
  }

  @override
  Future<void> close() {
    _turning?.cancel();
    _silence?.cancel();
    unawaited(_events?.cancel());
    return super.close();
  }
}
