const mushafPages = 604;

/// An ayah's place in the Mushaf.
class AyahRef implements Comparable<AyahRef> {
  const AyahRef(this.surah, this.ayah);

  /// "2:255"; null when it is anything else.
  static AyahRef? parse(Object? text) {
    if (text is! String) return null;
    final parts = text.split(':');
    if (parts.length != 2) return null;
    final surah = int.tryParse(parts[0]);
    final ayah = int.tryParse(parts[1]);
    if (surah == null || surah < 1 || surah > 114) return null;
    return ayah == null || ayah < 1 ? null : AyahRef(surah, ayah);
  }

  /// 1–114.
  final int surah;
  final int ayah;

  @override
  int compareTo(AyahRef other) => surah == other.surah
      ? ayah.compareTo(other.ayah)
      : surah.compareTo(other.surah);

  @override
  bool operator ==(Object other) =>
      other is AyahRef && other.surah == surah && other.ayah == ayah;

  @override
  int get hashCode => Object.hash(surah, ayah);

  @override
  String toString() => '$surah:$ayah';
}

/// A word's place in its ayah.
class WordRef {
  const WordRef(this.ayah, this.number, this.text);

  final AyahRef ayah;

  /// From 1.
  final int number;

  /// With its marks.
  final String text;

  /// "2:255:3".
  String get location => '$ayah:$number';

  @override
  bool operator ==(Object other) =>
      other is WordRef && other.ayah == ayah && other.number == number;

  @override
  int get hashCode => Object.hash(ayah, number);
}

class Ayah {
  const Ayah({
    required this.ref,
    required this.page,
    required this.juz,
    required this.text,
    required this.plain,
  });

  final AyahRef ref;
  final int page;
  final int juz;

  /// With its marks.
  final String text;

  /// In simple spelling, for the search.
  final String plain;
}

class Surah {
  const Surah({
    required this.number,
    required this.nameAr,
    required this.nameEn,
    required this.ayahs,
  });

  final int number;
  final String nameAr;
  final String nameEn;

  /// Never empty.
  final List<Ayah> ayahs;

  int get page => ayahs.first.page;
  int get juz => ayahs.first.juz;

  /// Revealed in Madinah, as the King Fahd Mushaf's index says.
  bool get isMadani => const {
    2, 3, 4, 5, 8, 9, 13, 22, 24, 33, 47, 48, 49, 55, 57, 58, 59, //
    60, 61, 62, 63, 64, 65, 66, 76, 98, 99, 110,
  }.contains(number);
}

/// A quarter of a hizb.
class Quarter {
  const Quarter({
    required this.number,
    required this.ayah,
    required this.page,
    required this.text,
  });

  /// 1–240 in the whole Mushaf.
  final int number;
  final AyahRef ayah;
  final int page;
  final String text;

  int get juz => (number - 1) ~/ 8 + 1;
  int get hizb => (number - 1) ~/ 4 + 1;

  /// 0–3.
  int get inHizb => (number - 1) % 4;
}

class MushafIndex {
  MushafIndex({required this.surahs, required this.quarters});

  /// In order.
  final List<Surah> surahs;
  final List<Quarter> quarters;

  late final _byNumber = {for (final s in surahs) s.number: s};

  /// The first ayah that starts on each page, and the last.
  late final Map<int, Ayah> _first = () {
    final first = <int, Ayah>{};
    for (final s in surahs) {
      for (final a in s.ayahs) {
        first.putIfAbsent(a.page, () => a);
      }
    }
    return first;
  }();
  late final _last = {
    for (final s in surahs)
      for (final a in s.ayahs) a.page: a,
  };

  Surah? surah(int number) => _byNumber[number];

  Ayah? ayah(AyahRef ref) {
    final ayahs = surah(ref.surah)?.ayahs;
    return ayahs == null || ref.ayah < 1 || ref.ayah > ayahs.length
        ? null
        : ayahs[ref.ayah - 1];
  }

  int? pageOf(AyahRef ref) => ayah(ref)?.page;

  /// Of the pages before [page] when no ayah starts on it.
  T? _near<T>(Map<int, T> map, int page) {
    for (var p = page; p > 0; p--) {
      if (map[p] case final found?) return found;
    }
    return null;
  }

  AyahRef firstAyahOf(int page) =>
      _near(_first, page)?.ref ?? const AyahRef(1, 1);

  /// The last surah on the page, as the page's own header says.
  Surah surahAt(int page) =>
      surah(_near(_last, page)?.ref.surah ?? 1) ?? surahs.first;

  int juzAt(int page) => _near(_last, page)?.juz ?? 1;

  AyahRef get last => surahs.last.ayahs.last.ref;

  AyahRef? after(AyahRef ref) {
    if (ref.ayah < (surah(ref.surah)?.ayahs.length ?? 0)) {
      return AyahRef(ref.surah, ref.ayah + 1);
    }
    return surah(ref.surah + 1) == null ? null : AyahRef(ref.surah + 1, 1);
  }

  AyahRef? before(AyahRef ref) {
    if (ref.ayah > 1) return AyahRef(ref.surah, ref.ayah - 1);
    final previous = surah(ref.surah - 1);
    return previous?.ayahs.last.ref;
  }
}
