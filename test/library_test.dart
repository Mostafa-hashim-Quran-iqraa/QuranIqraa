import 'package:flutter_test/flutter_test.dart';
import 'package:quran_iqraa/library/library.dart';
import 'package:quran_iqraa/library/mistake.dart';
import 'package:quran_iqraa/library/tajweed.dart';
import 'package:quran_iqraa/mushaf/mushaf_index.dart';

import 'fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const ayah = AyahRef(2, 3);

  test('saves and removes pages and ayahs, and keeps them', () async {
    final store = await emptyStore();
    LibraryCubit(store)
      ..toggle('hafs', page: 2)
      ..toggle('hafs', page: 2, ayah: ayah);
    final cubit = LibraryCubit(store);
    final shelf = cubit.state.shelf('hafs');
    expect(shelf.ofPage(2), isNotNull);
    expect(shelf.ayahs, [ayah]);
    expect(cubit.state.shelf('warsh').bookmarks, isEmpty);
    cubit.toggle('hafs', page: 2);
    expect(cubit.state.shelf('hafs').ofPage(2), isNull);
    expect(cubit.state.shelf('hafs').ayahs, [ayah]);
  });

  test('turning the pages keeps one recent page', () async {
    final cubit = LibraryCubit(await emptyStore());
    for (final page in [10, 11, 12, 300, 301, 10]) {
      cubit.read('hafs', page);
    }
    expect(cubit.state.shelf('hafs').recents, [10, 301, 12]);
    expect(cubit.state.shelf('hafs').lastPage, 10);
  });

  test('a deleted tag leaves its bookmarks', () async {
    final cubit = LibraryCubit(await emptyStore());
    final tag = cubit.createTag(' حفظ ')!;
    expect(cubit.createTag('حفظ')!.id, tag.id);
    expect(cubit.createTag('  '), isNull);
    cubit.add('hafs', Bookmark(page: 2, date: DateTime(2026), tags: {tag.id}));
    cubit.deleteTag(tag.id);
    expect(cubit.state.tags, isEmpty);
    expect(cubit.state.shelf('hafs').bookmarks.single.tags, isEmpty);
  });

  test('an export is imported once, its tags by name', () async {
    final from = LibraryCubit(await emptyStore());
    from.createTag('أول');
    final tag = from.createTag('مراجعة')!;
    from
      ..add('hafs', Bookmark(page: 5, date: DateTime(2026), tags: {tag.id}))
      ..add('hafs', Bookmark(page: 2, ayah: ayah, date: DateTime(2026)));
    final text = from.export();

    final to = LibraryCubit(await emptyStore());
    final own = to.createTag('مراجعة')!;
    expect(to.import(text), 2);
    expect(to.import(text), 0);
    expect(to.state.shelf('hafs').ofPage(5)!.tags, {own.id});
    expect(to.import('not json'), isNull);
    expect(to.import('{"a": 1}'), isNull);
  });

  test(
    'a mistake is kept, exported, and marked again after correcting',
    () async {
      final madd = TajweedRule.find('madd')!;
      Mistake mistake() => Mistake(
        word: const WordRef(ayah, 2, 'كلمة'),
        page: 2,
        rule: madd,
        kind: madd.kind('lazim'),
        date: DateTime(2026),
      );
      final from = LibraryCubit(await emptyStore());
      from
        ..addMistake('hafs', mistake())
        ..correct('hafs', mistake(), DateTime(2026, 2))
        ..read('hafs', 9)
        ..toggle('hafs', page: 9);
      expect(from.state.shelf('hafs').openMistakes, isEmpty);

      final to = LibraryCubit(await emptyStore());
      expect(to.import(from.export()), 2);
      expect(to.import(from.export()), 0);
      final kept = to.state.shelf('hafs').mistakes.single;
      expect(kept.kind!.id, 'lazim');
      expect(kept.word.text, 'كلمة');
      expect(kept.corrected, DateTime(2026, 2));

      to.addMistake('hafs', mistake());
      expect(to.state.shelf('hafs').openMistakes, {'$ayah:2'});
      to.removeMistake('hafs', mistake());
      expect(to.state.shelf('hafs').mistakes, isEmpty);
    },
  );

  test(
    'marking a mistake that was heard does not make it one of hand',
    () async {
      Mistake mistake({bool automatic = false}) => Mistake(
        word: const WordRef(ayah, 2, 'كلمة'),
        page: 2,
        rule: TajweedRule.find('madd')!,
        date: DateTime(2026),
        automatic: automatic,
      );
      final library = LibraryCubit(await emptyStore())
        ..addMistake('hafs', mistake(automatic: true))
        ..addMistake('hafs', mistake());
      expect(library.state.shelf('hafs').mistakes.single.needsReciting, isTrue);
      library
        ..correct('hafs', mistake(), DateTime(2026, 2))
        ..addMistake('hafs', mistake());
      expect(library.state.shelf('hafs').mistakes.single.automatic, isFalse);
    },
  );

  test('the rules\' ids are their own', () {
    expect({for (final r in tajweedRules) r.id}.length, tajweedRules.length);
    for (final r in tajweedRules) {
      expect({for (final k in r.kinds) k.id}.length, r.kinds.length);
    }
  });

  test('broken saved bookmarks are left out', () {
    final shelf = Shelf.read({
      'lastPage': 900,
      'recents': [1, 'x', 700],
      'bookmarks': [
        {'page': 0, 'date': 1},
        {'page': 3, 'date': 1, 'ayah': '200:1'},
        {'page': 3, 'date': 1},
      ],
    });
    expect(shelf.lastPage, isNull);
    expect(shelf.recents, [1]);
    expect(shelf.bookmarks.single.page, 3);
  });
}
