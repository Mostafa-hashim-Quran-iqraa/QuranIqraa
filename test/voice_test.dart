import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:quran_iqraa/mushaf/mushaf_index.dart';
import 'package:quran_iqraa/voice/phoneme_index.dart';
import 'package:quran_iqraa/voice/recitation_follower.dart';
import 'package:quran_iqraa/voice/voice_model_cubit.dart';

import 'fakes.dart';

void main() {
  group('the place of a recitation', () {
    final lines = File('assets/voice/hafs.txt').readAsLinesSync();
    final index = PhonemeIndex.parse(lines.join('\n'));
    final sounds = {
      for (final line in lines) line.split('\t')[0]: line.split('\t')[1],
    };
    // As the phone heard them.
    const istiadha = 'ءَعُۥۥذُبِللَااهِمِنَششَيطَاانِررَجِۦۦۦۦم';
    const basmala = 'بِسمِللَااهِررَحمَاانِررَحِۦۦۦۦم';
    const rahman = 'فَبِءَييِءَاالَااااءِرَببِكُمَااتُكَذذِبَاان';

    VoiceMatches find(String text) => index.find(PhonemeIndex.idsOf(text));

    test('has every ayah, and every sound is known', () {
      expect(lines, hasLength(6236));
      for (final text in sounds.values) {
        expect(PhonemeIndex.idsOf(text), hasLength(text.length));
      }
    });

    test('an ayah of its own', () {
      final found = find(sounds['112:1']!);
      expect(found.sure, isTrue);
      expect(found.all.single.ayah, const AyahRef(112, 1));
      expect((found.all.single.from, found.all.single.to), (1, 4));
    });

    test('after the istiadha and the basmala', () {
      expect(find(istiadha).all, isEmpty);
      expect(find(istiadha + basmala).all, isEmpty);
      final found = find(istiadha + basmala + sounds['111:1']!);
      expect(found.all.single.ayah, const AyahRef(111, 1));
      // An ayah that starts like the istiadha.
      final words = sounds['2:67']!;
      final from = words.indexOf('ءَعُۥۥذُبِل');
      expect(find(words.substring(from)).all.single.ayah, const AyahRef(2, 67));
    });

    test('words that are repeated give every place', () {
      final found = find(rahman);
      expect(found.sure, isFalse);
      expect(found.all, hasLength(31));
      expect(found.all.every((m) => m.ayah.surah == 55), isTrue);
    });

    test('too few sounds, or none of the Quran, give nothing', () {
      expect(find('قُل').all, isEmpty);
      expect(find('').all, isEmpty);
      expect(find('شُكرَننجَزِۦۦلَنيَاصَدِۦۦقِيلعَزِۦۦز').sure, isFalse);
    });

    test('an ayah with mistakes in it', () {
      // As the reader recited it, wrong on purpose.
      final found = find(
        'صِرَااطَللَذِۦۦنَءَنعَمتَعَلَيهُمغَيرَءَلمَغدِۦۦبِعَلَيهُم',
      );
      expect(found.all.single.ayah, const AyahRef(1, 7));
    });
  });

  group('following a reader', () {
    final lines = File('assets/voice/hafs.txt').readAsLinesSync();
    final index = PhonemeIndex.parse(lines.join('\n'));
    final sounds = {
      for (final line in lines) line.split('\t')[0]: line.split('\t')[1],
    };
    const vowel = (rule: 'lahn', kind: 'vowel');
    const missing = (rule: 'lahn', kind: 'missing');

    /// Reads [text] a few sounds at a time, as the model hears them.
    (List<ReadWord>, List<String?>) read(
      String text, {
      AyahRef from = const AyahRef(1, 1),
      double certainty = 1,
    }) {
      final follower = RecitationFollower(index)..start(from);
      final heard = [
        for (final (i, id) in PhonemeIndex.idsOf(text).indexed)
          HeardSound(id, i * 3, certainty),
      ];
      final words = <ReadWord>[];
      final places = <String?>[];
      for (var n = 6; n < heard.length; n += 6) {
        final step = follower.add(heard.sublist(0, n));
        words.addAll(step.read);
        places.add(step.current?.location);
      }
      final end = follower.add(heard).and(follower.finish());
      return (words..addAll(end.read), places..add(end.current?.location));
    }

    String ayahs(int surah, int from, int to) =>
        [for (var a = from; a <= to; a++) sounds['$surah:$a']!].join();

    Map<String, Set<HeardMistake>> wrong(List<ReadWord> words) => {
      for (final w in words)
        if (w.mistakes.isNotEmpty) w.location: w.mistakes,
    };

    test('every word is read once, in order, and right', () {
      final (words, places) = read(ayahs(1, 1, 7));
      expect(words, hasLength(29));
      expect(words.first.location, '1:1:1');
      expect(words.last.location, '1:7:9');
      expect(wrong(words), isEmpty);
      expect(places.last, '1:7:9');
    });

    test('from the middle, after the istiadha, and into the next surah', () {
      const istiadha = 'ءَعُۥۥذُبِللَااهِمِنَششَيطَاانِررَجِۦۦۦۦم';
      final text =
          istiadha + ayahs(112, 2, 4) + sounds['1:1']! + ayahs(113, 1, 2);
      final (words, _) = read(text, from: const AyahRef(112, 1));
      expect(words.first.location, '112:2:1');
      expect(words.last.location, '113:2:4');
      expect(wrong(words), isEmpty);
      // The basmala need not be said.
      final (without, _) = read(
        ayahs(112, 1, 4) + ayahs(113, 1, 2),
        from: const AyahRef(112, 1),
      );
      expect(without.last.location, '113:2:4');
      expect(wrong(without), isEmpty);
    });

    test('a changed vowel is a mistake only when it was heard surely', () {
      final text = ayahs(1, 6, 7).replaceFirst('عَلَيهِم', 'عَلَيهُم');
      final (words, _) = read(text);
      expect(wrong(words), {
        '1:7:4': {vowel},
      });
      expect(wrong(read(text, certainty: 0.8).$1), isEmpty);
    });

    test('a word left out, and one said again rightly', () {
      final text = sounds['1:5']! + sounds['1:6']!;
      final without = ayahs(1, 2, 5).replaceFirst('رَببِل', '');
      expect(
        wrong(read(without).$1).values.expand((m) => m),
        contains(missing),
      );

      final again = text.replaceFirst('نَعبُدُ', 'نَعبَدُنَعبُدُ');
      final (words, _) = read(ayahs(1, 2, 4) + again);
      final of = [
        for (final w in words)
          if (w.location == '1:5:2') w.mistakes,
      ];
      expect(of.last, isEmpty);
    });

    test('stopping at a word is no mistake', () {
      // "Rabbi l-alamin", and "rabb" with a stop before it is said again.
      final text = sounds['1:2']!.replaceFirst('رَببِل', 'رَببرَببِل');
      expect(wrong(read(sounds['1:1']! + text).$1), isEmpty);
    });

    test('talk that is not of the Mushaf is not followed', () {
      final (words, places) = read(
        'كُنتُمبَارِحفِلبَيتوَشُفتُمُحَممَدوَبَعدَكدَنِمت',
      );
      expect(wrong(words), isEmpty);
      expect(places.last, isNull);
    });

    test('what is read from another page marks nothing here', () {
      final heard = ayahs(55, 33, 36);
      expect(wrong(read(heard, from: const AyahRef(2, 255)).$1), isEmpty);
      expect(wrong(read(heard, from: const AyahRef(18, 1)).$1), isEmpty);
    });

    test('goes on for a whole surah', () {
      final (words, _) = read(ayahs(18, 1, 110), from: const AyahRef(18, 1));
      expect(wrong(words), isEmpty);
      expect({for (final w in words) w.location}, hasLength(1579));
    });
  });

  group('the download of the model', () {
    late Directory folder;
    const files = [VoiceFile('a', 4), VoiceFile('b', 6)];

    setUp(() => folder = Directory.systemTemp.createTempSync('voice'));
    tearDown(() => folder.deleteSync(recursive: true));

    Future<VoiceModelCubit> cubit(
      MockClient client, {
      List<Duration> delays = const [],
    }) async => VoiceModelCubit(
      await emptyStore(),
      folder,
      client: () => client,
      files: files,
      delays: delays,
    );

    final bodies = {
      'a': [1, 2, 3, 4],
      'b': [1, 2, 3, 4, 5, 6],
    };

    test('gets both, and finds them the next time', () async {
      final client = MockClient(
        (r) async => http.Response.bytes(bodies[r.url.pathSegments.last]!, 200),
      );
      final first = await cubit(client);
      expect(first.state.status, isA<VoiceModelMissing>());
      await first.download();
      expect(first.state.status, isA<VoiceModelReady>());
      expect((await cubit(client)).state.status, isA<VoiceModelReady>());
      expect(folder.listSync(), hasLength(2));
    });

    test('goes on from where it stopped', () async {
      final asked = <String?>[];
      var broken = true;
      final model = await cubit(
        MockClient((r) async {
          final body = bodies[r.url.pathSegments.last]!;
          final range = r.headers['Range'];
          asked.add(range);
          if (body.length == 6 && broken) {
            return http.Response.bytes(body.sublist(0, 2), 200);
          }
          return range == null
              ? http.Response.bytes(body, 200)
              : http.Response.bytes(body.sublist(2), 206);
        }),
      );
      await model.download();
      expect((model.state.status as VoiceModelMissing).failed, isTrue);
      broken = false;
      await model.download();
      expect(model.state.status, isA<VoiceModelReady>());
      expect(asked, [null, null, 'bytes=2-']);
      expect(File('${folder.path}/b').readAsBytesSync(), bodies['b']);
    });

    test(
      'a cut one goes on by itself, now or when the app is opened',
      () async {
        final asked = <String?>[];
        var offline = false;
        final model = await cubit(
          MockClient((r) async {
            final range = r.headers['Range'];
            asked.add(range);
            if (offline) throw http.ClientException('abort');
            final body = bodies[r.url.pathSegments.last]!;
            final from = range == null
                ? 0
                : int.parse(range.split(RegExp('[=-]'))[1]);
            return http.Response.bytes(
              body.sublist(from, min(from + 2, body.length)),
              from == 0 ? 200 : 206,
            );
          }),
          delays: const [Duration.zero],
        );
        offline = true;
        await model.download();
        expect(asked, [null, null]);
        expect((model.state.status as VoiceModelMissing).failed, isTrue);
        offline = false;
        asked.clear();
        await model.goOn();
        expect(asked, [null, 'bytes=2-', null, 'bytes=2-', 'bytes=4-']);
        expect(model.state.status, isA<VoiceModelReady>());
        // Files that do not open are not gotten again unasked.
        await model.discard();
        asked.clear();
        await model.goOn();
        expect(asked, isEmpty);
      },
    );

    test('a server that has nothing leaves nothing', () async {
      final model = await cubit(
        MockClient((_) async => http.Response('', 404)),
      );
      await model.download();
      expect((model.state.status as VoiceModelMissing).failed, isTrue);
      expect(folder.listSync(), isEmpty);
    });
  });
}
