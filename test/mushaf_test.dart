import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_iqraa/mushaf/mushaf_index.dart';
import 'package:quran_iqraa/mushaf/mushaf_search.dart';
import 'package:quran_iqraa/mushaf/mushaf_settings.dart';
import 'package:quran_iqraa/mushaf/mushaf_settings_cubit.dart';
import 'package:quran_iqraa/mushaf/riwaya.dart';

import 'fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final index = sampleIndex();

  test('settings come back from JSON as they were', () {
    final settings = MushafSettings.standard
        .copyWith(night: true, fontStep: 3, bold: true, showHeader: false)
        .withColors(
          darkPresets[2].colors.change(
            MushafPart.text,
            const Color(0xFF123456),
          ),
        );
    expect(
      MushafSettings.read(jsonDecode(jsonEncode(settings.toJson()))),
      settings,
    );
  });

  test('what cannot be read falls back', () {
    expect(MushafSettings.read('nonsense'), MushafSettings.standard);
    final read = MushafSettings.read({
      'riwaya': 'a later one',
      'night': 'yes',
      'fontStep': 99,
      'light': {'text': 'red', 'background': 0xFF112233},
    });
    expect(read.riwaya, Riwaya.hafs);
    expect(read.night, false);
    expect(read.fontStep, largestFontStep);
    expect(
      read.light[MushafPart.text],
      lightPresets.first.colors[MushafPart.text],
    );
    expect(read.light[MushafPart.background], const Color(0xFF112233));
  });

  test('a riwaya that the SDK does not have opens as Hafs', () async {
    final store = await emptyStore({
      'mushaf_settings': jsonEncode(
        MushafSettings.standard.copyWith(riwaya: Riwaya.warsh).toJson(),
      ),
    });
    final cubit = MushafSettingsCubit(store, available: {Riwaya.hafs});
    expect(cubit.state.riwaya, Riwaya.hafs);
    cubit.apply(cubit.state.copyWith(night: true));
    expect(
      MushafSettingsCubit(store, available: {Riwaya.hafs}).state.night,
      true,
    );
  });

  test('the index knows what is on a page', () {
    expect(index.firstAyahOf(2), const AyahRef(2, 1));
    expect(index.firstAyahOf(30), const AyahRef(2, 1));
    expect(index.surahAt(60).number, 3);
    expect(index.after(const AyahRef(1, 2)), const AyahRef(2, 1));
    expect(index.after(const AyahRef(3, 2)), null);
    expect(index.before(const AyahRef(2, 1)), const AyahRef(1, 2));
    expect(index.before(const AyahRef(1, 1)), null);
  });

  group('search', () {
    final search = MushafSearch(index);

    test('finds words without their marks', () {
      final hits = search.find('الحمد لله');
      expect(hits.single.ayah!.ref, const AyahRef(1, 2));
    });

    test('finds a surah by either name', () {
      expect(search.find('سورة البقره').first.surah.number, 2);
      expect(search.find('ali imran').first.surah.number, 3);
      expect(search.surahs('ال عمران').single.number, 3);
    });

    test('finds a place by its numbers', () {
      expect(search.find('2:3').single.ayah!.ref, const AyahRef(2, 3));
      expect(search.find('٢:٣').single.ayah!.ref, const AyahRef(2, 3));
      expect(search.find('البقرة 4').single.ayah!.ref, const AyahRef(2, 4));
      expect(search.find('50').single.page, 50);
      expect(search.find('605'), isEmpty);
      expect(search.find('2:300'), isEmpty);
    });

    test('nothing for nothing', () => expect(search.find('  '), isEmpty));
  });
}
