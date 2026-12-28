import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_iqraa/app/app.dart';
import 'package:quran_iqraa/app/app_settings.dart';
import 'package:quran_iqraa/audio/ayah_files.dart';
import 'package:quran_iqraa/audio/recitation_audio.dart';
import 'package:quran_iqraa/audio/reciters_cubit.dart';
import 'package:quran_iqraa/home/phone_widgets.dart';
import 'package:quran_iqraa/mushaf/mushaf_index.dart';
import 'package:quran_iqraa/mushaf/riwaya.dart';
import 'package:quran_iqraa/screens/reader_page.dart';
import 'package:quran_iqraa/screens/search_page.dart';
import 'package:quran_iqraa/voice/voice_model_cubit.dart';

import 'fakes.dart';

void main() {
  late FakeMushafSdk sdk;
  late FakeAudio audio;
  late FakePhoneWidgets widgets;
  late AppSettingsCubit settings;

  Future<void> start(
    WidgetTester tester, {
    Map<String, Object> kept = const {},
    bool onAndroid = true,
  }) async {
    tester.view
      ..physicalSize = const Size(780, 1688)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final store = await emptyStore(kept);
    audio = FakeAudio();
    settings = AppSettingsCubit(store);
    await tester.pumpWidget(
      QuranApp(
        store: store,
        settings: settings,
        sdk: sdk,
        files: AyahFiles(Directory('nowhere')),
        audio: audio,
        reciters: RecitersCubit(
          store,
          client: () => MockClient(
            (_) async =>
                http.Response.bytes(utf8.encode(jsonEncode(recitations)), 200),
          ),
        ),
        voiceModel: VoiceModelCubit(store, Directory('.')),
        ear: FakeEar(),
        widgets: onAndroid ? widgets : null,
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 500));
  }

  setUp(() {
    sdk = FakeMushafSdk();
    widgets = FakePhoneWidgets();
  });

  /// The Mushaf that opens, as it was kept.
  Map<String, Object> riwaya(Riwaya riwaya) {
    sdk.available = Riwaya.values.toSet();
    return {
      'mushaf_settings': jsonEncode({'riwaya': riwaya.name}),
    };
  }

  testWidgets('a command before the Mushaf is ready plays when it is', (
    tester,
  ) async {
    sdk.opening = Completer();
    await start(tester);
    var over = false;
    unawaited(widgets.press!(const TogglePlaying()).then((_) => over = true));
    await tester.pump(const Duration(seconds: 1));
    expect(audio.opened, 0);
    expect(widgets.shown, isEmpty);

    sdk.opening!.complete();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(audio.clip!.step.ayah, const AyahRef(1, 1));
    expect(over, true);
  });

  testWidgets('a Mushaf that does not come ends the waiting', (tester) async {
    sdk.opening = Completer();
    await start(tester);
    var over = false;
    unawaited(widgets.press!(const TogglePlaying()).then((_) => over = true));
    await tester.pump(const Duration(seconds: 9));
    expect(over, true);
    expect(audio.opened, 0);
    sdk.opening!.complete();
    await tester.pump(const Duration(milliseconds: 100));
    expect(audio.opened, 0);
  });

  testWidgets('the buttons work the player', (tester) async {
    await start(tester, kept: {'recitation_last': '"2:2"'});
    await widgets.press!(const TogglePlaying());
    expect(audio.clip!.step.ayah, const AyahRef(2, 2));
    await widgets.press!(const NextAyah());
    expect(audio.clip!.step.ayah, const AyahRef(2, 3));
    await widgets.press!(const PreviousAyah());
    expect(audio.clip!.step.ayah, const AyahRef(2, 2));
    await widgets.press!(const TogglePlaying());
    expect(audio.playing, false);
    await tester.pump();
  });

  testWidgets('next with nothing playing goes on from the last ayah', (
    tester,
  ) async {
    await start(tester, kept: {'recitation_last': '"2:2"'});
    await widgets.press!(const NextAyah());
    expect(audio.clip!.step.ayah, const AyahRef(2, 3));
    await tester.pump();
  });

  testWidgets('listen plays that ayah only', (tester) async {
    await start(tester);
    await widgets.press!(const ListenTo(AyahRef(2, 3)));
    expect(audio.clip!.step.ayah, const AyahRef(2, 3));
    expect(audio.next!(audio.clip!), null);
    await tester.pump();
  });

  testWidgets('next after listen goes on to the ayah after it', (tester) async {
    await start(tester);
    await widgets.press!(const ListenTo(AyahRef(2, 2)));
    await widgets.press!(const NextAyah());
    expect(audio.clip!.step.ayah, const AyahRef(2, 3));
    await tester.pump();
  });

  testWidgets('a riwaya numbered otherwise leaves the ayah of the player', (
    tester,
  ) async {
    await start(tester, kept: riwaya(Riwaya.warsh));
    expect((widgets.shown.last.toJson()['player']! as Map)['keeps'], true);
  });

  testWidgets('a riwaya numbered as Hafs tells its ayah', (tester) async {
    await start(tester, kept: riwaya(Riwaya.shubah));
    expect((widgets.shown.last.toJson()['player']! as Map)['keeps'], false);
  });

  testWidgets('a riwaya without recitations plays nothing, and says so', (
    tester,
  ) async {
    await start(tester, kept: riwaya(Riwaya.warsh));
    expect(widgets.shown.last.canPlay, false);
    await widgets.press!(const TogglePlaying());
    expect(audio.opened, 0);
    widgets.tap!(const OpenAndPlay());
    await tester.pumpAndSettle();
    expect(audio.opened, 0);
    expect(find.textContaining('التلاوات متاحة'), findsOneWidget);
    expect(find.byType(ReaderPage), findsOneWidget);
  });

  testWidgets('the player widget follows the ayah, the reciter and the pause', (
    tester,
  ) async {
    await start(tester, kept: {'recitation_last': '"2:2"'});
    final first = widgets.shown.last;
    expect(first.ayah, const AyahRef(2, 2));
    expect(first.text, 'ذَٰلِكَ');
    expect(first.surahAr, 'البقرة');
    expect(first.reciterAr, 'محمود خليل الحصري');
    expect((first.playing, first.canPlay), (false, true));

    await widgets.press!(const TogglePlaying());
    await tester.pump();
    expect(widgets.shown.last.playing, true);
    audio.finishClip();
    await tester.pump();
    expect(widgets.shown.last.ayah, const AyahRef(2, 3));
    await widgets.press!(const TogglePlaying());
    await tester.pump();
    expect(widgets.shown.last.playing, false);
  });

  testWidgets('only a change is told', (tester) async {
    await start(tester);
    await widgets.press!(const TogglePlaying());
    await tester.pump();
    final told = widgets.shown.length;
    audio.progress(const Duration(seconds: 1));
    audio.progress(const Duration(seconds: 2));
    await tester.pump();
    expect(widgets.shown.length, told);
  });

  testWidgets('playing that failed shows play again', (tester) async {
    await start(tester);
    await widgets.press!(const TogglePlaying());
    audio.fail(RecitationProblem.offline);
    await tester.pump();
    expect(widgets.shown.last.playing, false);
  });

  testWidgets('the reading widget follows the page and the language', (
    tester,
  ) async {
    await start(tester);
    expect(widgets.shown.last.page, 1);
    widgets.tap!(const OpenPage(50));
    await tester.pumpAndSettle();
    expect(find.byType(ReaderPage), findsOneWidget);
    expect(widgets.shown.last.page, 50);
    expect(widgets.shown.last.pageSurahEn, "Ali 'Imran");
    settings.selectLanguage('en');
    await tester.pump();
    expect(widgets.shown.last.language, 'en');
  });

  testWidgets('an ayah opens its page, over what was open', (tester) async {
    await start(tester);
    widgets.tap!(const OpenPage(50));
    await tester.pumpAndSettle();
    widgets.tap!(const OpenAyah(AyahRef(2, 3)));
    await tester.pumpAndSettle();
    final page = tester.widget<ReaderPage>(find.byType(ReaderPage));
    expect((page.page, page.ayah), (2, const AyahRef(2, 3)));
  });

  testWidgets('an ayah that is counted otherwise opens its surah', (
    tester,
  ) async {
    await start(tester, kept: riwaya(Riwaya.warsh));
    widgets.tap!(const OpenAyah(AyahRef(2, 3)));
    await tester.pumpAndSettle();
    final page = tester.widget<ReaderPage>(find.byType(ReaderPage));
    expect((page.page, page.ayah), (2, null));
  });

  testWidgets('search opens the search', (tester) async {
    await start(tester);
    widgets.tap!(const OpenSearch());
    await tester.pumpAndSettle();
    expect(find.byType(SearchPage), findsOneWidget);
  });

  testWidgets('open and play does both', (tester) async {
    await start(tester, kept: {'recitation_last': '"3:1"'});
    widgets.tap!(const OpenAndPlay());
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 500));
    expect(audio.clip!.step.ayah, const AyahRef(3, 1));
    expect(tester.widget<ReaderPage>(find.byType(ReaderPage)).page, 50);
  });

  testWidgets('without widgets the app is as it was', (tester) async {
    await start(tester, onAndroid: false);
    expect(find.text('سورة البقرة'), findsOneWidget);
    expect(widgets.press, null);
  });
}
