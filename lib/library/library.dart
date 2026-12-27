import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../app/store.dart';
import '../mushaf/mushaf_index.dart';
import 'mistake.dart';

/// A saved page, or a saved ayah when [ayah] is not null.
class Bookmark {
  const Bookmark({
    required this.page,
    required this.date,
    this.ayah,
    this.tags = const {},
  });

  final int page;
  final AyahRef? ayah;
  final DateTime date;

  /// The tags' ids.
  final Set<int> tags;

  bool isSame(Bookmark other) => other.ayah == ayah && other.page == page;

  Bookmark withTags(Set<int> tags) =>
      Bookmark(page: page, ayah: ayah, date: date, tags: tags);

  Map<String, Object?> toJson() => {
    'page': page,
    if (ayah case final ayah?) 'ayah': '$ayah',
    'date': date.millisecondsSinceEpoch,
    if (tags.isNotEmpty) 'tags': [...tags],
  };

  static Bookmark? read(Object? json) {
    if (json is! Map) return null;
    final page = json['page'];
    final date = json['date'];
    if (page is! int || page < 1 || page > mushafPages || date is! int) {
      return null;
    }
    final ayah = AyahRef.parse(json['ayah']);
    if (json['ayah'] != null && ayah == null) return null;
    return Bookmark(
      page: page,
      ayah: ayah,
      date: DateTime.fromMillisecondsSinceEpoch(date),
      tags: json['tags'] is List
          ? (json['tags'] as List).whereType<int>().toSet()
          : const {},
    );
  }
}

class Tag {
  const Tag(this.id, this.name);

  final int id;
  final String name;
}

enum BookmarkSort { date, place, tag }

/// The places in one numbering of the ayahs.
class Shelf {
  const Shelf({
    this.lastPage,
    this.recents = const [],
    this.bookmarks = const [],
    this.mistakes = const [],
  });

  final int? lastPage;

  /// The newest first.
  final List<int> recents;
  final List<Bookmark> bookmarks;

  /// The newest first.
  final List<Mistake> mistakes;

  Shelf copyWith({
    int? lastPage,
    List<int>? recents,
    List<Bookmark>? bookmarks,
    List<Mistake>? mistakes,
  }) => Shelf(
    lastPage: lastPage ?? this.lastPage,
    recents: recents ?? this.recents,
    bookmarks: bookmarks ?? this.bookmarks,
    mistakes: mistakes ?? this.mistakes,
  );

  List<Mistake> mistakesOn(WordRef word) => [
    ...mistakes.where((m) => m.word == word),
  ];

  /// The words with a mistake that is not corrected, by [WordRef.location].
  Set<String> get openMistakes => {
    for (final m in mistakes)
      if (m.isOpen) m.word.location,
  };

  Bookmark? ofPage(int page) =>
      bookmarks.where((b) => b.ayah == null && b.page == page).firstOrNull;

  Bookmark? ofAyah(AyahRef ayah) =>
      bookmarks.where((b) => b.ayah == ayah).firstOrNull;

  List<AyahRef> get ayahs => [for (final b in bookmarks) ?b.ayah];

  Map<String, Object?> toJson() => {
    'lastPage': lastPage,
    'recents': recents,
    'bookmarks': [for (final b in bookmarks) b.toJson()],
    if (mistakes.isNotEmpty) 'mistakes': [for (final m in mistakes) m.toJson()],
  };

  static Shelf read(Object? json) {
    if (json is! Map) return const Shelf();
    bool isPage(Object? p) => p is int && p >= 1 && p <= mushafPages;
    return Shelf(
      lastPage: isPage(json['lastPage']) ? json['lastPage'] as int : null,
      recents: json['recents'] is List
          ? (json['recents'] as List).where(isPage).cast<int>().toList()
          : const [],
      bookmarks: json['bookmarks'] is List
          ? (json['bookmarks'] as List).map(Bookmark.read).nonNulls.toList()
          : const [],
      mistakes: json['mistakes'] is List
          ? (json['mistakes'] as List).map(Mistake.read).nonNulls.toList()
          : const [],
    );
  }
}

class Library {
  const Library({
    this.shelves = const {},
    this.tags = const [],
    this.sort = BookmarkSort.date,
  });

  /// By `Riwaya.numbering`.
  final Map<String, Shelf> shelves;
  final List<Tag> tags;
  final BookmarkSort sort;

  Shelf shelf(String numbering) => shelves[numbering] ?? const Shelf();

  Library copyWith({
    Map<String, Shelf>? shelves,
    List<Tag>? tags,
    BookmarkSort? sort,
  }) => Library(
    shelves: shelves ?? this.shelves,
    tags: tags ?? this.tags,
    sort: sort ?? this.sort,
  );

  Map<String, Object?> toJson() => {
    'app': 'quran_iqraa',
    'shelves': {for (final e in shelves.entries) e.key: e.value.toJson()},
    'tags': [
      for (final t in tags) {'id': t.id, 'name': t.name},
    ],
    'sort': sort.name,
  };

  static Library read(Object? json) {
    if (json is! Map) return const Library();
    return Library(
      shelves: json['shelves'] is Map
          ? {
              for (final e in (json['shelves'] as Map).entries)
                '${e.key}': Shelf.read(e.value),
            }
          : const {},
      tags: [
        if (json['tags'] is List)
          for (final t in json['tags'] as List)
            if (t case {'id': final int id, 'name': final String name})
              Tag(id, name),
      ],
      sort:
          BookmarkSort.values
              .where((s) => s.name == json['sort'])
              .firstOrNull ??
          BookmarkSort.date,
    );
  }
}

/// The reader's places: the last page, the recent ones, bookmarks and tags,
/// and the mistakes to correct.
class LibraryCubit extends Cubit<Library> {
  LibraryCubit(this._store) : super(Library.read(_store.read(_key)));

  static const _key = 'library';
  static const _recents = 5;
  final Store _store;

  void _set(Library library) {
    emit(library);
    _store.write(_key, library.toJson());
  }

  void _setShelf(String numbering, Shelf shelf) =>
      _set(state.copyWith(shelves: {...state.shelves, numbering: shelf}));

  void _setBookmarks(String numbering, List<Bookmark> bookmarks) => _setShelf(
    numbering,
    state.shelf(numbering).copyWith(bookmarks: bookmarks),
  );

  void _setMistakes(String numbering, List<Mistake> mistakes) =>
      _setShelf(numbering, state.shelf(numbering).copyWith(mistakes: mistakes));

  /// While reading. A page near the newest recent one takes its place, so that
  /// turning the pages does not fill the list.
  void read(String numbering, int page) {
    final shelf = state.shelf(numbering);
    if (shelf.lastPage == page) return;
    final near =
        shelf.recents.isNotEmpty && (shelf.recents.first - page).abs() <= 3;
    _setShelf(
      numbering,
      shelf.copyWith(
        lastPage: page,
        recents: [
          page,
          for (final p in near ? shelf.recents.skip(1) : shelf.recents)
            if (p != page) p,
        ].take(_recents).toList(),
      ),
    );
  }

  /// Saves the page, or the ayah on it; removes it when it was saved.
  void toggle(String numbering, {required int page, AyahRef? ayah}) {
    final shelf = state.shelf(numbering);
    final saved = ayah == null ? shelf.ofPage(page) : shelf.ofAyah(ayah);
    saved == null
        ? add(numbering, Bookmark(page: page, ayah: ayah, date: DateTime.now()))
        : remove(numbering, saved);
  }

  void add(String numbering, Bookmark bookmark) => _setBookmarks(numbering, [
    bookmark,
    for (final b in state.shelf(numbering).bookmarks)
      if (!b.isSame(bookmark)) b,
  ]);

  void remove(String numbering, Bookmark bookmark) => _setBookmarks(numbering, [
    for (final b in state.shelf(numbering).bookmarks)
      if (!b.isSame(bookmark)) b,
  ]);

  /// The same mistake again is a new one, not corrected. One that was heard is
  /// not made the reader's own by marking it.
  void addMistake(String numbering, Mistake mistake) {
    final before = state.shelf(numbering).mistakes;
    if (!mistake.automatic &&
        before.any((m) => m.needsReciting && m.isSame(mistake))) {
      return;
    }
    _setMistakes(numbering, [
      mistake,
      for (final m in before)
        if (!m.isSame(mistake)) m,
    ]);
  }

  /// [at] is null when it is not corrected after all.
  void correct(String numbering, Mistake mistake, DateTime? at) =>
      _setMistakes(numbering, [
        for (final m in state.shelf(numbering).mistakes)
          m.isSame(mistake) ? m.withCorrected(at) : m,
      ]);

  void removeMistake(String numbering, Mistake mistake) =>
      _setMistakes(numbering, [
        for (final m in state.shelf(numbering).mistakes)
          if (!m.isSame(mistake)) m,
      ]);

  void sortBy(BookmarkSort sort) => _set(state.copyWith(sort: sort));

  /// Null when the name is empty; the same tag for the same name.
  Tag? createTag(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return null;
    if (state.tags.where((t) => t.name == trimmed).firstOrNull case final t?) {
      return t;
    }
    final id = state.tags.fold(0, (max, t) => t.id > max ? t.id : max) + 1;
    final tag = Tag(id, trimmed);
    _set(state.copyWith(tags: [...state.tags, tag]));
    return tag;
  }

  void renameTag(int id, String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    _set(
      state.copyWith(
        tags: [for (final t in state.tags) t.id == id ? Tag(id, trimmed) : t],
      ),
    );
  }

  void deleteTag(int id) => _set(
    state.copyWith(
      tags: [
        for (final t in state.tags)
          if (t.id != id) t,
      ],
      shelves: {
        for (final MapEntry(:key, value: shelf) in state.shelves.entries)
          key: shelf.copyWith(
            bookmarks: [
              for (final b in shelf.bookmarks)
                b.withTags({...b.tags}..remove(id)),
            ],
          ),
      },
    ),
  );

  String export() => const JsonEncoder.withIndent('  ').convert(state.toJson());

  /// Adds the bookmarks and the mistakes of an [export] that are not here yet,
  /// and says how many; null when [text] is not one.
  int? import(String text) {
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      return null;
    }
    if (json is! Map || json['app'] != 'quran_iqraa') return null;
    final other = Library.read(json);
    final ids = {for (final t in other.tags) t.id: ?createTag(t.name)?.id};
    var added = 0;
    for (final MapEntry(key: numbering, value: shelf)
        in other.shelves.entries) {
      for (final b in shelf.bookmarks.reversed) {
        if (state.shelf(numbering).bookmarks.any(b.isSame)) continue;
        add(numbering, b.withTags({for (final t in b.tags) ?ids[t]}));
        added++;
      }
      for (final m in shelf.mistakes.reversed) {
        if (state.shelf(numbering).mistakes.any(m.isSame)) continue;
        addMistake(numbering, m);
        added++;
      }
    }
    return added;
  }
}
