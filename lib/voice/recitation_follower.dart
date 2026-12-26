import 'dart:math';
import 'dart:typed_data';

import '../mushaf/mushaf_index.dart';
import 'phoneme_index.dart';

/// A mistake that was heard, by the ids of a `TajweedRule` and its kind.
typedef HeardMistake = ({String rule, String? kind});

/// A word that the reader has gone past.
class ReadWord {
  const ReadWord(this.ayah, this.number, [this.mistakes = const {}]);

  final AyahRef ayah;

  /// In its ayah, from 1.
  final int number;

  /// Empty when it was read right.
  final Set<HeardMistake> mistakes;

  /// As `WordRef.location`.
  String get location => '$ayah:$number';

  @override
  String toString() => '$location $mistakes';
}

/// Where the reader is, and what was read since the last time.
class FollowedStep {
  const FollowedStep({this.current, this.read = const []});

  /// The word being read. Null when what is heard is not in the Mushaf near
  /// the last one.
  final ReadWord? current;
  final List<ReadWord> read;

  /// This and what came after it.
  FollowedStep and(FollowedStep next) =>
      FollowedStep(current: next.current, read: [...read, ...next.read]);
}

/// Follows a reader word by word, and compares the sounds of each word with
/// the Mushaf's.
///
/// The best way through the Mushaf's sounds is kept for every place near the
/// reader, as each sound is heard: said right, another in its place, one added
/// or left out, or a leap to the start of another word, as a reader does who
/// repeats or leaves words out. "Outside" is a place of its own, for what is
/// no part of the Mushaf. A word is judged only when a few sounds after it
/// have made its place sure.
class RecitationFollower {
  RecitationFollower(PhonemeIndex index) : _text = index.words;

  final PhonemeWords _text;

  // The costs. A sound said right costs nothing.
  static const _left = 2;
  static const _added = 2;
  static const _outside = 1;
  static const _leaving = 5;
  static const _entering = 4;
  static const _back = 6;
  static const _ahead = 9;
  static const _never = 1 << 20;

  /// How sure the model has to be of a sound to call it a mistake. Reciters
  /// who made none were rarely heard wrong above this, and mistakes that were
  /// made on purpose were not below it.
  static const _certain = 0.965;

  /// The longest between two sounds without a stop, in steps of 40 ms.
  static const _joined = 5;

  /// Sounds heard after a word before it is judged.
  static const _lag = 9;

  /// Words looked at on each side of a word, to be sure that the reader is
  /// there, and the least sounds of them that have to be right.
  static const _wordsAround = 8;
  static const _leastRight = 8;

  /// Sounds to hear around the first words before they are judged.
  static const _atStart = 24;

  /// What a leap counts for, in wrong sounds.
  static const _leap = 3;

  /// Sounds of the Mushaf kept before and after the reader's place.
  static const _behind = 500;
  static const _before = 1400;

  /// Words left out by a leap ahead that are a mistake. After more than these
  /// the reader has gone to another place.
  static const _mostSkipped = 8;

  int _low = 0;
  Int32List _costs = Int32List(0);
  int _outsideCost = 0;
  var _rows = <_Row>[];
  int _heard = 0;
  _Sound? _sound;

  /// What may be the isti'adha, which is in no ayah. Null when it is over.
  List<_Sound>? _opening;

  /// Where the last judged word ended, when nothing was heard after it yet.
  int? _from;
  _Pass? _lastPass;

  /// The judged words that tell of where the reader is, the last of them last.
  final _judged = <_Pass>[];
  final _done = <int>{};
  int _longMunfasil = 0;
  int _shortMunfasil = 0;

  /// Starts at [ayah], or any word after it. The first [heard] sounds were
  /// before that.
  void start(AyahRef ayah, {int heard = 0}) {
    final word = _text.all[_text.firstWords[ayah] ?? 0];
    final place = _text.basmalas[word.start] ?? word.start;
    _rows = [];
    _from = null;
    _lastPass = null;
    _judged.clear();
    _done.clear();
    _longMunfasil = 0;
    _shortMunfasil = 0;
    _heard = heard;
    _sound = null;
    _opening = [];
    _low = place;
    _costs = Int32List(min(_before, _text.sounds.length - _low) + 1)
      ..fillRange(0, min(_before, _text.sounds.length - _low) + 1, _never);
    _costs[0] = 0;
    for (var j = 1; j < _costs.length - 1; j++) {
      // The nearest of the places that sound alike.
      if (_startsWord(_low + j)) _costs[j] = 2 + j ~/ 300;
    }
    _outsideCost = 3;
  }

  bool _startsWord(int place) {
    if (place >= _text.sounds.length) return false;
    final word = _text.wordAt[place];
    return word >= 0
        ? _text.all[word].start == place
        : place == 0 || _text.wordAt[place - 1] >= 0;
  }

  /// [heard] is all that was heard.
  FollowedStep add(List<HeardSound> heard) {
    for (; _heard < heard.length; _heard++) {
      final next = heard[_heard];
      final sound = _sound;
      if (sound != null && next.id == sound.id) {
        sound.hold(next);
      } else {
        // A sound is known when the next one starts: it may be held longer.
        if (sound != null) _hear(sound..next = next.at);
        _sound = _Sound(next);
      }
    }
    return _look(_lag);
  }

  /// Nothing more will be heard.
  FollowedStep finish() {
    if (_sound case final sound?) _hear(sound);
    _sound = null;
    return _look(0);
  }

  void _hear(_Sound sound) {
    final opening = _opening;
    if (opening == null) return _place(sound);
    opening.add(sound);
    final rest = PhonemeIndex.withoutIstiadha([for (final s in opening) s.id]);
    if (rest.isEmpty) return;
    _opening = null;
    opening.skip(opening.length - rest.length).forEach(_place);
  }

  void _place(_Sound sound) {
    final n = _costs.length;
    final next = Int32List(n);
    final ops = Uint8List(n);
    var best = _never;
    var at = 0;
    for (var j = 0; j < n; j++) {
      var cost = _costs[j] + _added;
      var op = _Op.added;
      if (j > 0) {
        final said =
            _costs[j - 1] + _differs(_text.sounds[_low + j - 1], sound.id);
        if (said <= cost) (cost, op) = (said, _Op.said);
      }
      next[j] = cost;
      ops[j] = op;
      if (cost < best) (best, at) = (cost, j);
    }
    // Outside the Mushaf, or leaving it.
    final stays = _outsideCost + _outside;
    final leaves = best + _leaving;
    final outsideFrom = leaves < stays ? at : -1;
    final outside = min(stays, leaves);
    final here = _text.wordAt[min(_low + at, _text.sounds.length - 1)];
    final fromOutside = outside + _entering < best + _back;
    for (var j = 0; j < n - 1; j++) {
      if (!_startsWord(_low + j)) continue;
      final far = (_text.wordAt[_low + j] - here).abs() ~/ 12;
      final leap = min(outside + _entering, best + (j <= at ? _back : _ahead));
      final int cost = leap + min(far, 4);
      if (cost < next[j]) {
        next[j] = cost;
        ops[j] = fromOutside ? _Op.entered : _Op.leapt;
      }
    }
    for (var j = 1; j < n; j++) {
      final cost = next[j - 1] + _left;
      if (cost < next[j]) {
        next[j] = cost;
        ops[j] = _Op.left;
      }
      // A basmala between two surahs need not be said.
      if (_text.basmalas[_low + j] case final basmala? when basmala >= _low) {
        if (next[basmala - _low] < next[j]) {
          next[j] = next[basmala - _low];
          ops[j] = _Op.unsaid;
        }
      }
    }
    var least = outside;
    for (final cost in next) {
      if (cost < least) least = cost;
    }
    for (var j = 0; j < n; j++) {
      next[j] = min(next[j] - least, _never);
    }
    _costs = next;
    _outsideCost = outside - least;
    _rows.add(_Row(_low, ops, at, outsideFrom, sound));
    if (_rows.length > _mostRows) _rows.removeRange(0, _mostRows ~/ 3);
  }

  static const _mostRows = 240;

  static int _differs(int said, int heard) {
    if (said == heard) return 0;
    final a = Sound.kind(said);
    final b = Sound.kind(heard);
    if (a != b) return a == SoundKind.mark || b == SoundKind.mark ? 3 : 5;
    return a == SoundKind.letter ? (Sound.near(said, heard) ? 2 : 3) : 2;
  }

  /// The best place now; null outside the Mushaf.
  int? get _best {
    var best = _outsideCost;
    int? at;
    for (var j = 0; j < _costs.length; j++) {
      if (_costs[j] < best || (at == null && _costs[j] == best)) {
        (best, at) = (_costs[j], j);
      }
    }
    return at == null ? null : _low + at;
  }

  FollowedStep _look(int lag) {
    if (_rows.isEmpty) return const FollowedStep();
    final place = _best;
    final passes = _passes(place);
    final read = <ReadWord>[];
    var judged = -1;
    for (final (i, pass) in passes.indexed) {
      final isTip = i == passes.length - 1;
      if (isTip && lag > 0) break;
      if (_rows.length - 1 - pass.lastRow < lag) break;
      final (:right, :wrong) = _around(passes, i);
      // At the start there is little to tell the place by.
      if (lag > 0 && right + wrong < _atStart) break;
      final before = i == 0 ? _lastPass : passes[i - 1];
      final after = isTip ? null : passes[i + 1];
      if (right >= _leastRight && wrong * 6 <= right) {
        read.addAll(_judge(before, pass, after));
      }
      _judged.add(pass);
      if (_judged.length > _wordsAround) _judged.removeAt(0);
      judged = i;
    }
    if (judged >= 0) {
      final last = passes[judged];
      _lastPass = last;
      _rows.removeRange(0, last.lastRow + 1);
      _from = last.wholeEnd ? _text.all[last.word].end : null;
      for (final pass in passes) {
        pass.lastRow -= last.lastRow + 1;
      }
    }
    if (place != null) _move(place);
    final tip = passes.isEmpty ? null : passes.last;
    return FollowedStep(
      current: place == null || tip == null || !_isSure(passes)
          ? null
          : ReadWord(_text.all[tip.word].ayah, _text.all[tip.word].number),
      read: read,
    );
  }

  /// What was heard around the word at [i]: sounds as they are in the Mushaf,
  /// and others. What is read from another place may be like a word or two of
  /// this one.
  ({int right, int wrong}) _around(List<_Pass> passes, int i) {
    var right = 0;
    var wrong = 0;
    for (final pass in [..._judged, ...passes.skip(i + 1).take(_wordsAround)]) {
      right += pass.right;
      wrong += pass.wrong + pass.extra;
    }
    return (right: right, wrong: wrong);
  }

  /// Whether the last of what was heard is like the Mushaf, there.
  bool _isSure(List<_Pass> passes) {
    var said = 0;
    var wrong = 0;
    final all = [?_lastPass, ...passes];
    for (final pass in all.reversed) {
      said += pass.right;
      wrong += pass.wrong;
      if (said + wrong >= 10) break;
    }
    return said >= 7 && wrong * 3 <= said;
  }

  /// Goes back over [_rows] from [place], and gives the words it went through.
  List<_Pass> _passes(int? place) {
    final events = <_Event>[];
    var row = _rows.length - 1;
    var at = place;
    while (row >= 0) {
      final r = _rows[row];
      if (at == null) {
        if (r.outsideFrom >= 0) {
          at = r.low + r.outsideFrom;
          // It was there after this very sound.
          at = _undo(r, row, at, events, afterSound: true);
        }
      } else {
        at = _undo(r, row, at, events);
      }
      row--;
    }
    final passes = <_Pass>[];
    var leaps = 0;
    for (final event in events.reversed) {
      if (event.leapt) leaps += _leap;
      if (event.place < 0) {
        if (passes.isNotEmpty && !event.leapt) passes.last.added(event);
        if (event.leapt && passes.isNotEmpty) passes.last.closed = true;
        continue;
      }
      final word = _text.wordAt[event.place];
      if (word < 0) {
        if (passes.isNotEmpty) passes.last.closed = true;
        continue;
      }
      final same =
          passes.isNotEmpty &&
          passes.last.word == word &&
          !passes.last.closed &&
          event.place == passes.last.nextPlace;
      if (!same) {
        final w = _text.all[word];
        final pass = _Pass(word, w.start, w.end, event.place);
        // What was left out at its start went with the last judged word.
        if (passes.isEmpty && _from == w.start && event.place > w.start) {
          for (var p = w.start; p < event.place; p++) {
            pass.add(_Event(p, null, event.row), isRight: false);
          }
        }
        passes.add(pass..extra = leaps);
        leaps = 0;
      }
      passes.last.add(
        event,
        isRight: _text.sounds[event.place] == event.sound?.id,
      );
    }
    return passes;
  }

  /// Undoes one heard sound: the place before it, or null for outside.
  int? _undo(
    _Row r,
    int row,
    int place,
    List<_Event> events, {
    bool afterSound = false,
  }) {
    var at = place;
    var leapt = afterSound;
    while (true) {
      final op = r.ops[at - r.low];
      // A leap is after the sound is said, from the best place then.
      final said = leapt && op != _Op.said && op != _Op.added ? _Op.added : op;
      switch (said) {
        case _Op.said:
          events.add(_Event(at - 1, r.sound, row));
          return at - 1;
        case _Op.added:
          events.add(_Event(-1, r.sound, row));
          return at;
        case _Op.left:
          events.add(_Event(at - 1, null, row));
          at--;
        case _Op.unsaid:
          at = _text.basmalas[at]!;
        case _Op.leapt:
          events.add(_Event(-1, null, row)..leapt = true);
          at = r.low + r.bestPlace;
          leapt = true;
        case _Op.entered:
          events.add(_Event(-1, null, row)..leapt = true);
          if (r.outsideFrom < 0) return null;
          at = r.low + r.outsideFrom;
          leapt = true;
      }
    }
  }

  /// Keeps the reader in the middle of what is looked at.
  void _move(int place) {
    final before = place - _low;
    final after = _low + _costs.length - 1 - place;
    final end = _text.sounds.length;
    if (before <= 2 * _behind &&
        (after >= _before ~/ 2 || _low + _costs.length - 1 >= end)) {
      return;
    }
    final low = max(0, place - _behind);
    final n = min(_before + _behind, end - low) + 1;
    final costs = Int32List(n)..fillRange(0, n, _never);
    for (var j = 0; j < n; j++) {
      final old = low + j - _low;
      if (old >= 0 && old < _costs.length) costs[j] = _costs[old];
    }
    _low = low;
    _costs = costs;
  }

  List<ReadWord> _judge(_Pass? before, _Pass pass, _Pass? after) {
    final out = <ReadWord>[];
    ReadWord word(int w, [Set<HeardMistake> mistakes = const {}]) =>
        ReadWord(_text.all[w].ayah, _text.all[w].number, mistakes);
    // Words that were leapt over, unless they were read before.
    if (before != null && before.wholeEnd && pass.wholeStart) {
      final skipped = pass.word - before.word - 1;
      if (skipped > 0 &&
          skipped <= _mostSkipped &&
          pass.isRight &&
          before.isRight) {
        for (var w = before.word + 1; w < pass.word; w++) {
          if (_done.add(w)) out.add(word(w, {Mistakes.missing}));
        }
      }
    }
    // Broken off, to say it again.
    if (!pass.wholeStart || !pass.wholeEnd) return out;
    final known =
        pass.isRight ||
        (before?.isRight ?? false) && (after == null || after.isRight);
    if (!known) return out;
    _done.add(pass.word);
    out.add(word(pass.word, _mistakes(pass)));
    return out;
  }

  Set<HeardMistake> _mistakes(_Pass pass) {
    final word = _text.all[pass.word];
    final out = <HeardMistake>{};
    final events = pass.events;
    final end = _stoppedAt(events) ?? events.length;
    final letters = events
        .take(end)
        .where((e) => Sound.kind(_text.sounds[e.place]) == SoundKind.letter);
    final left = letters.where((e) => e.sound == null).length;
    if (pass.right == 0 || left * 2 > letters.length) return {Mistakes.missing};
    for (final (i, event) in events.indexed.take(end)) {
      final said = _text.sounds[event.place];
      final sound = event.sound;
      if (sound == null) {
        if (Sound.kind(said) == SoundKind.letter) {
          // The first one may have joined the word before.
          if (i > 1 && i < events.length - 2) out.add(Mistakes.missing);
        } else if (_madd(event.place, word) case final madd?) {
          if (madd != Mistakes.munfasil) out.add(madd);
        }
      } else if (sound.id == said) {
        if (_isShort(event.place, sound, word) case final mistake?) {
          out.add(mistake);
        }
      } else if (said == Sound.ikhfa && sound.id == Sound.noon) {
        if (i < events.length - 1) out.add(Mistakes.ikhfa);
      } else if (sound.certainty >= _certain &&
          !Sound.areConfused(said, sound.id)) {
        final kind = Sound.kind(said);
        if (kind != Sound.kind(sound.id)) continue;
        if (kind == SoundKind.vowel) out.add(Mistakes.vowel);
        // The last letter changes with what comes after it.
        if (kind == SoundKind.letter && i < events.length - 1) {
          out.add(Mistakes.letter);
        }
      }
    }
    return out;
  }

  /// Where a word starts to sound otherwise because the reader stopped at it:
  /// its last vowel is not said, nor the noon of its tanween, and its taa may
  /// be a haa. Null when it was joined to the next one.
  int? _stoppedAt(List<_Event> events) {
    int said(int i) => _text.sounds[events[i].place];
    bool isVowel(int i) => i >= 0 && Sound.kind(said(i)) == SoundKind.vowel;
    var tail = events.length;
    if (isVowel(tail - 1)) tail--;
    if (tail > 0 &&
        Sound.nasals.contains(said(tail - 1)) &&
        isVowel(tail - 2)) {
      tail -= 2;
    }
    if (tail > 0 && said(tail - 1) == Sound.taa) tail--;
    final stopped = events
        .skip(tail)
        .any(
          (e) =>
              e.sound == null ||
              Sound.kind(e.sound!.id) == SoundKind.letter &&
                  e.sound!.id != _text.sounds[e.place] &&
                  !Sound.nasals.contains(e.sound!.id),
        );
    return stopped ? tail : null;
  }

  /// The madd longer than two counts that is at [place].
  HeardMistake? _madd(int place, PhonemeWord word) {
    if (Sound.kind(_text.sounds[place]) != SoundKind.madd ||
        _text.lengths[place] < 4) {
      return null;
    }
    if (place == word.end - 1) return word.isLast ? null : Mistakes.munfasil;
    if (_text.lengths[place] >= 6) return Mistakes.lazim;
    if (_text.sounds[place + 1] != Sound.hamza) return null;
    // "يا أيها" and "ها أنتم" are written as one word, and are two.
    return place == word.start + 2 &&
            Sound.calls.contains(_text.sounds[word.start])
        ? Mistakes.munfasil
        : Mistakes.muttasil;
  }

  HeardMistake? _isShort(int place, _Sound sound, PhonemeWord word) {
    final madd = _madd(place, word);
    if (madd == Mistakes.munfasil) {
      // Not when the reader stopped after it.
      if (sound.next - sound.last > _joined) return null;
      if (sound.length > 2) {
        _longMunfasil++;
        return null;
      }
      // Two counts are right too, for one who always reads so.
      return ++_shortMunfasil * 2 < _longMunfasil ? madd : null;
    }
    if (sound.length > 2) return null;
    if (madd != null) return madd;
    return _text.sounds[place] == Sound.noon &&
            _text.lengths[place] >= 4 &&
            place > word.start &&
            place < word.end - 1
        ? Mistakes.ghunnah
        : null;
  }
}

/// The mistakes that [RecitationFollower] tells of.
abstract final class Mistakes {
  static const vowel = (rule: 'lahn', kind: 'vowel');
  static const letter = (rule: 'lahn', kind: 'letter');
  static const missing = (rule: 'lahn', kind: 'missing');
  static const ikhfa = (rule: 'noon', kind: 'ikhfa');
  static const ghunnah = (rule: 'ghunnah', kind: null);
  static const munfasil = (rule: 'madd', kind: 'munfasil');
  static const muttasil = (rule: 'madd', kind: 'muttasil');
  static const lazim = (rule: 'madd', kind: 'lazim');
}

enum SoundKind { letter, vowel, madd, mark }

/// The sounds by their numbers in [phonemes].
abstract final class Sound {
  static int _of(int code) => phonemes.indexOf(String.fromCharCode(code));

  static final hamza = _of(0x621);
  static final noon = _of(0x646);
  static final ikhfa = _of(0x6ba);
  static final taa = _of(0x62a);
  static final calls = {_of(0x64a), _of(0x647)};
  static final nasals = {
    for (final c in const [0x646, 0x645, 0x6ba, 0x6fe]) _of(c),
  };

  static final _kinds = [
    for (final c in phonemes.codeUnits)
      switch (c) {
        0x64e || 0x64f || 0x650 || 0x6ea => SoundKind.vowel,
        0x627 || 0x6e5 || 0x6e6 => SoundKind.madd,
        0x6ba || 0x6fe || (>= 0x621 && <= 0x64a) => SoundKind.letter,
        _ => SoundKind.mark,
      },
  ];

  static SoundKind kind(int id) => _kinds[id];

  static final _near = [
    for (final group in const [
      '\u0633\u0635\u0632\u062b',
      '\u062a\u0637\u062f\u0636',
      '\u0630\u0638\u0632\u0636',
      '\u062d\u0647\u062e\u063a',
      '\u0621\u0639\u0647',
      '\u0642\u0643\u063a',
      '\u0646\u0645\u06ba\u06fe\u0644\u0631',
      '\u062c\u0634\u064a',
      '\u0628\u0645\u0641\u0648',
    ])
      {for (final c in group.codeUnits) _of(c)},
  ];

  static final _confused = [
    for (final pair in const [
      '\u0628\u0645',
      '\u0628\u062f',
      '\u0628\u0630',
      '\u0645\u0646',
      '\u0641\u062b',
      '\u0642\u0637',
      '\u062c\u062f',
    ])
      {for (final c in pair.codeUnits) _of(c)},
  ];

  /// Whether the model itself takes one for the other when it is said right.
  static bool areConfused(int a, int b) =>
      _confused.any((pair) => pair.contains(a) && pair.contains(b));

  /// Whether a reader may well say one for the other.
  static bool near(int a, int b) =>
      _near.any((group) => group.contains(a) && group.contains(b));
}

abstract final class _Op {
  static const said = 0;
  static const added = 1;
  static const left = 2;
  static const leapt = 3;
  static const entered = 4;
  static const unsaid = 5;
}

/// A sound for as long as it was held.
class _Sound {
  _Sound(HeardSound first)
    : id = first.id,
      last = first.at,
      next = first.at,
      certainty = first.certainty;

  final int id;
  int length = 1;

  /// When it was last heard anew, and when the next sound was.
  int last;
  int next;
  double certainty;

  void hold(HeardSound sound) {
    length++;
    last = next = sound.at;
    certainty = max(certainty, sound.certainty);
  }
}

/// How each place was come to with one heard sound.
class _Row {
  _Row(this.low, this.ops, this.bestPlace, this.outsideFrom, this.sound);

  final int low;
  final Uint8List ops;

  /// Where a leap was from.
  final int bestPlace;

  /// Where the reader left the Mushaf; -1 when already outside.
  final int outsideFrom;
  final _Sound sound;
}

/// A sound of the Mushaf and what was heard for it.
class _Event {
  _Event(this.place, this.sound, this.row);

  /// In the Mushaf's sounds; -1 for a sound that is not in it.
  final int place;

  /// Null when it was left out.
  final _Sound? sound;
  final int row;
  bool leapt = false;
}

/// One reading of a word.
class _Pass {
  _Pass(this.word, this._start, this._end, int from)
    : nextPlace = from,
      _first = from;

  final int word;
  final int _start;
  final int _end;
  int _first;
  int nextPlace;

  /// The sounds of the word, in order.
  final events = <_Event>[];
  bool closed = false;
  int lastRow = 0;
  int right = 0;
  int wrong = 0;

  /// Sounds said after its start that are of no place, and leaps to it.
  int extra = 0;

  bool get wholeStart => _first == _start;
  bool get wholeEnd => nextPlace == _end;

  /// Enough of it to be sure that it is this word.
  bool get isRight => right > 0 && wrong * 3 <= right + 1;

  void add(_Event event, {required bool isRight}) {
    if (events.isEmpty) _first = event.place;
    events.add(event);
    nextPlace = event.place + 1;
    lastRow = event.row;
    isRight ? right++ : wrong++;
  }

  void added(_Event event) {
    lastRow = max(lastRow, event.row);
    extra++;
  }
}
