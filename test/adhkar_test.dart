import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:quran_iqraa/app/store.dart';
import 'package:quran_iqraa/library/adhkar.dart';
import 'package:quran_iqraa/mushaf/mushaf_index.dart';

import 'fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the morning is from 3 until 14', () {
    expect([0, 2, 3, 13, 14, 23].map(DayPart.at), [
      DayPart.evening,
      DayPart.evening,
      DayPart.morning,
      DayPart.morning,
      DayPart.evening,
      DayPart.evening,
    ]);
  });

  test('every dhikr has its words, its count and its source', () async {
    final adhkar = await loadAdhkar();
    for (final part in DayPart.values) {
      final mine = adhkar.where((d) => d.isOf(part));
      expect(mine.length, greaterThan(10));
      for (final dhikr in mine) {
        expect(dhikr.quran.isEmpty, dhikr.text(part).isNotEmpty);
        expect(dhikr.times, greaterThan(0));
        expect(dhikr.sourceAr, isNotEmpty);
        expect(dhikr.sourceEn, isNotEmpty);
        expect(dhikr.virtueAr.isEmpty, dhikr.virtueEn.isEmpty);
      }
    }
  });

  test('the morning is not told in the evening, nor the evening in the '
      'morning', () async {
    for (final dhikr in await loadAdhkar()) {
      if (dhikr.isOf(DayPart.evening)) {
        expect(dhikr.text(DayPart.evening), isNot(startsWith('أَصْبَحْنَا')));
      }
      if (dhikr.isOf(DayPart.morning)) {
        expect(dhikr.text(DayPart.morning), isNot(startsWith('أَمْسَيْنَا')));
      }
    }
  });

  test('every dua has the ayahs of its place', () async {
    final groups = await loadDuas();
    expect(groups.first.nameAr, 'أدعية الأنبياء');
    for (final dua in groups.expand((g) => g.duas)) {
      final passage = dua.passage;
      expect(passage.from.surah, passage.to.surah);
      expect(
        passage.ayahs.length,
        passage.to.ayah - passage.from.ayah + 1,
        reason: '${passage.from}',
      );
      expect(passage.ayahs.every((text) => text.isNotEmpty), true);
    }
  });

  group('the counts', () {
    late Store store;
    late DateTime now;
    AdhkarCountsCubit open() => AdhkarCountsCubit(store, now: () => now);

    setUp(() async {
      store = await emptyStore();
      now = DateTime(2027, 1, 2, 6);
    });

    test('stop at the number of times', () {
      final cubit = open();
      for (var i = 0; i < 5; i++) {
        cubit.say(DayPart.morning, 2, 3);
      }
      expect(cubit.state[DayPart.morning], {2: 3});
    });

    test('are there after the app was closed', () {
      open()
        ..say(DayPart.morning, 2, 3)
        ..say(DayPart.evening, 0, 1);
      expect(open().state, {
        DayPart.morning: {2: 1},
        DayPart.evening: {0: 1},
      });
    });

    test('of the evening go on after midnight, and end with the night', () {
      now = DateTime(2027, 1, 2, 23);
      final cubit = open()..say(DayPart.evening, 0, 3);
      now = DateTime(2027, 1, 3, 1);
      cubit.say(DayPart.evening, 0, 3);
      expect(cubit.state[DayPart.evening], {0: 2});
      expect(open().state[DayPart.evening], {0: 2});
      now = DateTime(2027, 1, 3, 5);
      expect(open().state[DayPart.evening] ?? const {}, isEmpty);
      cubit.say(DayPart.morning, 1, 3);
      expect(cubit.state, {
        DayPart.morning: {1: 1},
      });
    });

    test('start over for one part', () {
      final cubit = open()
        ..say(DayPart.morning, 0, 3)
        ..say(DayPart.evening, 0, 3)
        ..restart(DayPart.morning);
      expect(cubit.state[DayPart.morning], isEmpty);
      expect(cubit.state[DayPart.evening], {0: 1});
    });
  });

  test('what was kept and cannot be read counts nothing', () async {
    final now = DateTime(2027, 1, 2, 6);
    final store = await emptyStore({
      'adhkar_counts': jsonEncode({
        'day': '2027-1-2',
        'morning': {'x': 1, '1': 'y', '2': 2},
        'evening': 5,
      }),
    });
    expect(AdhkarCountsCubit(store, now: () => now).state, {
      DayPart.morning: {2: 2},
      DayPart.evening: <int, int>{},
    });
  });

  test('the review has all that the app shows', () async {
    final review = File('docs/adhkar-review.md').readAsStringSync();
    for (final dhikr in await loadAdhkar()) {
      expect(review, contains(dhikr.sourceAr));
    }
    for (final group in await loadDuas()) {
      expect(review, contains('## ${group.nameAr}'));
    }
  });

  test('a passage knows its ayahs', () {
    const passage = Passage(
      from: AyahRef(3, 191),
      to: AyahRef(3, 194),
      surahAr: '',
      surahEn: '',
      ayahs: [],
    );
    expect(passage.has(const AyahRef(3, 192)), true);
    expect(passage.has(const AyahRef(3, 195)), false);
    expect(passage.has(null), false);
  });
}
