import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:quran_iqraa/audio/ayah_files.dart';
import 'package:quran_iqraa/audio/downloads_cubit.dart';
import 'package:quran_iqraa/audio/reciters.dart';
import 'package:quran_iqraa/mushaf/mushaf_index.dart';

import 'fakes.dart';

void main() {
  test('a reciter on our server plays from there', () {
    const reciter = Reciter('a', 'أ', 'A', audio: 'https://x.test/husary/');
    expect('${reciter.file('001001.mp3')}', 'https://x.test/husary/001001.mp3');
    expect(
      '${const Reciter('a', 'أ', 'A').file('001001.mp3')}',
      'https://everyayah.com/data/a/001001.mp3',
    );
  });

  final index = sampleIndex();
  final reciter = reciters.first;
  final surah = index.surah(2)!;
  late Directory folder;
  late AyahFiles files;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('downloads_test');
    files = AyahFiles(folder);
  });
  tearDown(() => folder.deleteSync(recursive: true));

  DownloadsCubit cubit(Future<http.Response> Function(http.Request) answer) =>
      DownloadsCubit(files, client: () => MockClient(answer));

  test(
    'a whole surah is there, with the basmala, and plays from the phone',
    () async {
      final asked = <String>[];
      final c = cubit((request) async {
        asked.add(request.url.pathSegments.last);
        return http.Response.bytes([1, 2, 3], 200);
      });
      await c.download(reciter, surah);
      expect(c.state.done, {(reciter, 2)});
      expect(c.state.running, isEmpty);
      expect(asked..sort(), [
        '001001.mp3', '002001.mp3', '002002.mp3', '002003.mp3', '002004.mp3', //
      ]);
      expect(files.find(reciter, const AyahRef(2, 1)).scheme, 'file');
      expect(files.find(reciter, const AyahRef(3, 1)).host, 'everyayah.com');

      // Another start of the app finds it.
      final again = cubit((_) async => http.Response('', 500));
      await again.look(reciter, index);
      expect(again.state.done, {(reciter, 2)});

      await again.delete(reciter, surah);
      expect(again.state.done, isEmpty);
      expect(files.local(reciter, const AyahRef(2, 1)).existsSync(), false);
      expect(files.local(reciter, const AyahRef(1, 1)).existsSync(), true);
    },
  );

  test('a download that breaks is not a downloaded surah', () async {
    final c = cubit(
      (request) async => request.url.path.endsWith('002003.mp3')
          ? http.Response('', 404)
          : http.Response.bytes([1], 200),
    );
    await c.download(reciter, surah);
    expect(c.state.done, isEmpty);
    expect(c.state.failed!.key, (reciter, 2));
    // Half a file, as when the app is closed while it writes.
    File('${files.local(reciter, const AyahRef(2, 3)).path}.part')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync([1]);
    await c.look(reciter, index);
    expect(c.state.done, isEmpty);
  });

  test('a cut one goes on by itself, now or when the app is opened', () async {
    var cuts = 1;
    final asked = <String>[];
    final c = DownloadsCubit(
      files,
      delays: const [Duration.zero],
      client: () => MockClient((request) async {
        asked.add(request.url.pathSegments.last);
        if (asked.last == '002003.mp3' && cuts-- > 0) {
          throw http.ClientException('abort');
        }
        return http.Response.bytes([1], 200);
      }),
    );
    await c.download(reciter, surah);
    expect(c.state.done, {(reciter, 2)});
    await c.delete(reciter, surah);

    cuts = 2;
    await c.download(reciter, surah);
    expect(c.state.done, isEmpty);
    expect(c.state.failed!.key, (reciter, 2));
    asked.clear();
    c.goOn();
    await c.stream.firstWhere((s) => s.done.isNotEmpty);
    expect(asked, contains('002003.mp3'));
    expect(asked, isNot(contains('002001.mp3')));
    asked.clear();
    c.goOn();
    await pumpEventQueue();
    expect(asked, isEmpty);
  });

  test('a cancelled one stops', () async {
    late DownloadsCubit c;
    c = cubit((_) async {
      c.cancel(reciter, 2);
      return http.Response.bytes([1], 200);
    });
    await c.download(reciter, surah);
    expect(c.state.running, isEmpty);
    expect(c.state.done, isEmpty);
    expect(c.state.failed, null);
  });
}
