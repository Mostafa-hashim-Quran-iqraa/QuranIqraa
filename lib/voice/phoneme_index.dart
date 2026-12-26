import 'dart:math';
import 'dart:typed_data';

import '../mushaf/mushaf_index.dart';

/// The sounds the model writes, each at its number in the model's output.
/// 0 is silence and 1 the end; neither is a sound.
const phonemes =
    '  '
    '\u0621\u0628\u062a\u062b\u062c\u062d\u062e'
    '\u062f\u0630\u0631\u0632\u0633\u0634\u0635'
    '\u0636\u0637\u0638\u0639\u063a\u0641\u0642'
    '\u0643\u0644\u0645\u0646\u0647\u0648\u064a'
    '\u0627\u06e6\u06e5\u064e\u064f\u0650\u06ea'
    '\u0640\u0672\u0687\u06ba\u06fe\u06dc\u0619';

/// A sound as the model wrote it.
class HeardSound {
  HeardSound(this.id, this.at, this.certainty);

  /// In [phonemes].
  final int id;

  /// When it started, in steps of 40 ms.
  final int at;

  /// How sure the model was, 0–1.
  double certainty;
}

/// A recited passage found in the Mushaf.
class VoiceMatch {
  const VoiceMatch({
    required this.ayah,
    required this.from,
    required this.to,
    required this.differences,
  });

  /// The one most of the passage is in.
  final AyahRef ayah;

  /// Its recited words, from 1, both included.
  final int from;
  final int to;

  /// Sounds that differ from what was heard.
  final int differences;

  @override
  String toString() => '$ayah:$from-$to ($differences)';
}

class VoiceMatches {
  const VoiceMatches(this.all, {this.sure = false});

  /// The best ones, in the Mushaf's order.
  final List<VoiceMatch> all;

  /// One place, with no other near it.
  final bool sure;
}

/// The Quran as sounds, to find a recited passage in.
///
/// Lengths do not matter to it: a madd of two counts and one of six are the
/// same place.
class PhonemeIndex {
  PhonemeIndex._(
    this._sounds,
    this._lengths,
    this._ayahs,
    this._starts,
    this._wordEnds,
  );

  /// A line for each ayah: "2:255", its sounds, and where each word ends in
  /// them. The basmala before a surah is joined to its first ayah, as it is
  /// recited.
  factory PhonemeIndex.parse(String text) {
    final sounds = BytesBuilder();
    final lengths = BytesBuilder();
    final ayahs = <AyahRef>[];
    final starts = <int>[];
    final ends = <List<int>>[];
    (List<int>, List<int>)? basmala;
    for (final line in text.split('\n')) {
      final parts = line.split('\t');
      if (parts.length != 3) continue;
      final ref = AyahRef.parse(parts[0])!;
      final raw = idsOf(parts[1]);
      final (ids, places) = _short(raw);
      final long = _lengthsOf(raw);
      basmala ??= (ids, long);
      if (ref.ayah == 1 && ref.surah != 1 && ref.surah != 9) {
        ayahs.add(ref);
        starts.add(sounds.length);
        ends.add(const []);
        sounds.add(basmala.$1);
        lengths.add(basmala.$2);
      }
      ayahs.add(ref);
      starts.add(sounds.length);
      ends.add([for (final e in parts[2].split(' ')) places[int.parse(e)]]);
      sounds.add(ids);
      lengths.add(long);
    }
    return PhonemeIndex._(
      sounds.takeBytes(),
      lengths.takeBytes(),
      ayahs,
      starts,
      ends,
    );
  }

  final Uint8List _sounds;

  /// How long each sound is held: a madd of four counts is 4.
  final Uint8List _lengths;
  final List<AyahRef> _ayahs;
  final List<int> _starts;

  /// Empty for a basmala that is not numbered.
  final List<List<int>> _wordEnds;

  static final Map<int, int> _numbers = {
    for (final (i, c) in phonemes.codeUnits.indexed)
      if (i > 1) c: i,
  };

  static List<int> idsOf(String text) => [
    for (final c in text.codeUnits) ?_numbers[c],
  ];

  /// Each run of a sound as one of it, and where each place went.
  static (List<int>, List<int>) _short(List<int> ids) {
    final out = <int>[];
    final places = <int>[];
    for (final (i, id) in ids.indexed) {
      places.add(out.length);
      if (i == 0 || ids[i - 1] != id) out.add(id);
    }
    return (out, places..add(out.length));
  }

  static List<int> _lengthsOf(List<int> ids) {
    final out = <int>[];
    for (final (i, id) in ids.indexed) {
      i > 0 && ids[i - 1] == id ? out.last++ : out.add(1);
    }
    return out;
  }

  /// The whole Quran's words, in order.
  late final PhonemeWords words = PhonemeWords._(this);

  static const _long = 36;
  static const _brief = 16;

  /// Less than this is in too many places.
  static const _least = 9;

  /// More places than this say nothing yet: the basmala, say.
  static const _most = 40;

  /// Where the end of [heard] is. Only its end, as the reciter goes on, and
  /// may have started with the isti'adha or gone back.
  VoiceMatches find(List<int> heard) {
    final ids = withoutIstiadha(_short(heard).$1);
    if (ids.length < _least) return const VoiceMatches([]);
    final long = _look(ids.sublist(max(0, ids.length - _long)), 0.25);
    if (long.all.isNotEmpty || ids.length <= _brief) return long;
    final brief = _look(ids.sublist(ids.length - _brief), 0.13);
    return brief.all.length > _most ? const VoiceMatches([]) : brief;
  }

  static final _istiadha = _short(
    idsOf(
      '\u0621\u064e\u0639\u064f\u06e5\u0630\u064f\u0628\u0650\u0644\u064e\u0627\u0647'
      '\u0650\u0645\u0650\u0646\u064e\u0634\u064e\u064a\u0637\u064e\u0627\u0646\u0650'
      '\u0631\u064e\u062c\u0650\u06e6\u0645',
    ),
  ).$1;

  /// What comes after "a'udhu billahi mina sh-shaytani r-rajim": nothing while
  /// it is still being said. It is in no ayah.
  static List<int> withoutIstiadha(List<int> ids) {
    final start = ids.sublist(0, min(ids.length, _istiadha.length + 6));
    // How far the beginning of [start] is from the beginning of it.
    var row = [for (var j = 0; j <= start.length; j++) j];
    var said = row.last;
    for (var i = 1; i <= _istiadha.length; i++) {
      final next = [i];
      for (var j = 1; j <= start.length; j++) {
        next.add(
          min(
            row[j - 1] + (_istiadha[i - 1] == start[j - 1] ? 0 : 1),
            min(row[j], next[j - 1]) + 1,
          ),
        );
      }
      row = next;
      said = min(said, row.last);
    }
    final whole = row.reduce(min);
    if (whole <= _istiadha.length ~/ 5) {
      return ids.sublist(row.indexOf(whole));
    }
    return ids.length < _istiadha.length && said <= ids.length ~/ 5
        ? const []
        : ids;
  }

  VoiceMatches _look(List<int> wanted, double allowed) {
    final n = wanted.length;
    final limit = (n * allowed).floor();
    final row = Int32List(n + 1);
    for (var i = 0; i <= n; i++) {
      row[i] = i;
    }
    // The ends of the passages, one for each place.
    var best = limit;
    final found = <(int, int)>[];
    for (var j = 0; j < _sounds.length; j++) {
      var corner = 0;
      final sound = _sounds[j];
      for (var i = 1; i <= n; i++) {
        final above = row[i];
        var d = corner + (wanted[i - 1] == sound ? 0 : 1);
        if (above + 1 < d) d = above + 1;
        if (row[i - 1] + 1 < d) d = row[i - 1] + 1;
        row[i] = d;
        corner = above;
      }
      final d = row[n];
      if (d > best + 2 || d > limit) continue;
      if (d < best) best = d;
      if (found.isNotEmpty && j - found.last.$1 < n) {
        if (d < found.last.$2) found.last = (j, d);
      } else {
        found.add((j, d));
      }
    }
    found.removeWhere((f) => f.$2 > best + 2);
    final matches = <VoiceMatch>[];
    for (final (end, d) in found) {
      if (d > best) continue;
      final match = _place(_startOf(wanted, end), end, d);
      if (match != null) matches.add(match);
    }
    if (found.length > _most) return const VoiceMatches([]);
    return VoiceMatches(
      matches,
      sure:
          found.length == 1 &&
          matches.length == 1 &&
          n > _brief &&
          best * 8 <= n,
    );
  }

  /// Aligns backwards from [end].
  int _startOf(List<int> wanted, int end) {
    final n = wanted.length;
    final row = [for (var i = 0; i <= n; i++) i];
    var best = n;
    var start = end;
    for (var j = end; j >= 0 && end - j < n + n ~/ 3; j--) {
      var corner = row[0];
      row[0]++;
      for (var i = 1; i <= n; i++) {
        final above = row[i];
        row[i] = min(
          corner + (wanted[n - i] == _sounds[j] ? 0 : 1),
          min(above, row[i - 1]) + 1,
        );
        corner = above;
      }
      if (row[n] < best) {
        best = row[n];
        start = j;
      }
    }
    return start;
  }

  int _entryAt(int place) {
    var low = 0;
    var high = _starts.length - 1;
    while (low < high) {
      final middle = (low + high + 1) >> 1;
      if (_starts[middle] <= place) {
        low = middle;
      } else {
        high = middle - 1;
      }
    }
    return low;
  }

  VoiceMatch? _place(int start, int end, int differences) {
    var most = 0;
    int? entry;
    for (var e = _entryAt(start); e <= _entryAt(end); e++) {
      if (_wordEnds[e].isEmpty) continue;
      final last = e + 1 < _starts.length ? _starts[e + 1] : _sounds.length;
      final int shared = min(end + 1, last) - max(start, _starts[e]);
      if (shared > most) (most, entry) = (shared, e);
    }
    if (entry == null) return null;
    final ends = _wordEnds[entry];
    int word(int place) {
      final i = ends.indexWhere((e) => place - _starts[entry!] < e);
      return i < 0 ? ends.length : i + 1;
    }

    return VoiceMatch(
      ayah: _ayahs[entry],
      from: word(max(start, _starts[entry])),
      to: word(end),
      differences: differences,
    );
  }
}

/// A word in the Quran's sounds: `sounds[start]` up to `sounds[end]`.
class PhonemeWord {
  const PhonemeWord(this.ayah, this.number, this.start, this.end, this.isLast);

  final AyahRef ayah;

  /// In its ayah, from 1.
  final int number;
  final int start;
  final int end;

  /// Of its ayah.
  final bool isLast;
}

/// The Quran as words, to follow a reader in. Each sound is once in [sounds],
/// however long it is held.
class PhonemeWords {
  PhonemeWords._(PhonemeIndex index)
    : sounds = index._sounds,
      lengths = index._lengths,
      wordAt = Int32List(index._sounds.length) {
    for (final (e, start) in index._starts.indexed) {
      final ends = index._wordEnds[e];
      if (ends.isEmpty) {
        final next = index._starts[e + 1];
        wordAt.fillRange(start, next, -1);
        basmalas[next] = start;
        continue;
      }
      firstWords[index._ayahs[e]] = all.length;
      var from = start;
      for (final (i, end) in ends.indexed) {
        wordAt.fillRange(from, start + end, all.length);
        all.add(
          PhonemeWord(
            index._ayahs[e],
            i + 1,
            from,
            start + end,
            i == ends.length - 1,
          ),
        );
        from = start + end;
      }
    }
  }

  final Uint8List sounds;
  final Uint8List lengths;

  /// The word of each sound, in [all]; -1 in a basmala that is not an ayah.
  final Int32List wordAt;
  final all = <PhonemeWord>[];
  final firstWords = <AyahRef, int>{};

  /// Where the basmala before a surah starts, by where the surah does.
  final basmalas = <int, int>{};
}
