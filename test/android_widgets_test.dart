import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_iqraa/home/android_widgets.dart';
import 'package:quran_iqraa/home/phone_widgets.dart';
import 'package:quran_iqraa/mushaf/mushaf_index.dart';

void main() {
  const channel = MethodChannel('com.iqraa.quran/widgets');
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  final commands = <WidgetCommand>[];
  final places = <WidgetPlace>[];
  final shown = <Object?>[];

  Future<ByteData?> send(String method, [Object? arguments]) =>
      messenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(MethodCall(method, arguments)),
        null,
      );

  AndroidWidgets start() => AndroidWidgets()
    ..listen(
      onCommand: (command) async => commands.add(command),
      onPlace: places.add,
    );

  const snapshot = WidgetsSnapshot(
    language: 'ar',
    ayah: AyahRef(1, 2),
    surahAr: 'الفاتحة',
    surahEn: 'Al-Fatihah',
    text: 'x',
    reciterAr: 'ا',
    reciterEn: 'a',
    playing: true,
    canPlay: true,
    page: 3,
    juz: 1,
    pageSurahAr: 'البقرة',
    pageSurahEn: 'Al-Baqarah',
  );

  setUp(() {
    commands.clear();
    places.clear();
    shown.clear();
    messenger.setMockMethodCallHandler(channel, (call) async {
      shown.add(call.arguments);
      return null;
    });
  });

  test('the buttons are understood', () async {
    start();
    for (final kind in ['toggle', 'next', 'previous']) {
      await send('press', {'kind': kind, 'ref': null});
    }
    await send('press', {'kind': 'listen', 'ref': '2:152'});
    expect(commands, [
      isA<TogglePlaying>(),
      isA<NextAyah>(),
      isA<PreviousAyah>(),
      isA<ListenTo>().having((c) => c.ayah, 'ayah', const AyahRef(2, 152)),
    ]);
  });

  test('the places are understood', () async {
    start();
    await send('open', {'kind': 'search', 'ref': null, 'page': 0});
    await send('open', {'kind': 'page', 'ref': null, 'page': 296});
    await send('open', {'kind': 'ayah', 'ref': '2:3', 'page': 0});
    await send('open', {'kind': 'play', 'ref': null, 'page': 0});
    expect(places, [
      isA<OpenSearch>(),
      isA<OpenPage>().having((p) => p.page, 'page', 296),
      isA<OpenAyah>().having((p) => p.ayah, 'ayah', const AyahRef(2, 3)),
      isA<OpenAndPlay>().having((p) => p.ayah, 'ayah', null),
    ]);
  });

  test('what is not known does nothing', () async {
    start();
    await send('press', {'kind': 'listen', 'ref': '200:1'});
    await send('press', 'x');
    await send('open', {'kind': 'page', 'page': 9999});
    await send('open', {'kind': 'ayah', 'ref': 'x'});
    expect([...commands, ...places], isEmpty);
  });

  test('the snapshot is sent, and again to who comes late', () async {
    final widgets = start();
    await send('hello');
    expect(shown, isEmpty);
    await widgets.show(snapshot);
    await send('hello');
    expect(shown.length, 2);
    final json = jsonDecode(shown.last! as String) as Map<String, dynamic>;
    expect((json['player'] as Map)['ref'], '1:2');
    expect((json['reading'] as Map)['page'], 3);
  });

  test('without the other end nothing breaks', () async {
    messenger.setMockMethodCallHandler(channel, null);
    await start().show(snapshot);
  });
}
