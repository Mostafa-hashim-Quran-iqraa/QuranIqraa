import 'mushaf_index.dart';

class SearchHit {
  const SearchHit({required this.surah, required this.page, this.ayah});

  final Surah surah;
  final int page;

  /// Null when the surah itself was found.
  final Ayah? ayah;
}

bool _isMark(int c) =>
    (c >= 0x0610 && c <= 0x061A) ||
    (c >= 0x064B && c <= 0x065F) ||
    c == 0x0670 ||
    c == 0x0640 ||
    (c >= 0x06D6 && c <= 0x06ED) ||
    (c >= 0x08D4 && c <= 0x08FF);

/// Without marks, and with the letters people type for one another made one:
/// "الأنعام", "الانعام". Digits become Western ones.
String simplify(String text) {
  final out = StringBuffer();
  for (final c in text.toLowerCase().runes) {
    if (_isMark(c)) continue;
    out.writeCharCode(switch (c) {
      0x0622 || 0x0623 || 0x0625 || 0x0671 => 0x0627, // آ أ إ ٱ
      0x0649 => 0x064A, // ى
      0x0629 => 0x0647, // ة
      0x0624 => 0x0648, // ؤ
      0x0626 => 0x064A, // ئ
      >= 0x0660 && <= 0x0669 => c - 0x0660 + 0x30,
      _ => c,
    });
  }
  return out.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Keeps the simple spelling of every ayah after the first search.
class MushafSearch {
  MushafSearch(this.index);

  final MushafIndex index;

  late final _ayahs = [
    for (final s in index.surahs)
      for (final a in s.ayahs) (s, a, simplify(a.plain), simplify(a.text)),
  ];

  static final _withNumber = RegExp(r'^(.*?)[\s:،,-]*(\d+)$');

  List<Surah> surahs(String name) {
    final wanted = simplify(name)
        .replaceFirst(RegExp(r'^(سوره|surah|sura) '), '')
        .replaceAll(RegExp("['’-]"), '');
    if (wanted.isEmpty) return index.surahs;
    return [
      for (final s in index.surahs)
        if (simplify(s.nameAr).contains(wanted) ||
            s.nameEn
                .toLowerCase()
                .replaceAll(RegExp("['’-]"), '')
                .contains(wanted))
          s,
    ];
  }

  /// A surah's name, "البقرة 255", "2:255", a page's number, or words of an
  /// ayah.
  List<SearchHit> find(String query) {
    final text = simplify(query.split('\n').first);
    if (text.isEmpty) return const [];
    if (_withNumber.firstMatch(text) case final match?) {
      final name = match[1]!.trim();
      final number = int.tryParse(match[2]!) ?? 0;
      final page = name.isEmpty && number >= 1 && number <= mushafPages;
      final surahNumber = int.tryParse(name);
      final named = surahNumber != null
          ? [?index.surah(surahNumber)]
          : name.isEmpty
          ? const <Surah>[]
          : surahs(name);
      return [
        if (page) SearchHit(surah: index.surahAt(number), page: number),
        for (final s in named)
          if (index.ayah(AyahRef(s.number, number)) case final ayah?)
            SearchHit(surah: s, page: ayah.page, ayah: ayah),
      ];
    }
    if (text.length < 2) return const [];
    return [
      for (final s in surahs(text)) SearchHit(surah: s, page: s.page),
      for (final (surah, ayah, plain, marked) in _ayahs)
        if (plain.contains(text) || marked.contains(text))
          SearchHit(surah: surah, page: ayah.page, ayah: ayah),
    ];
  }
}
