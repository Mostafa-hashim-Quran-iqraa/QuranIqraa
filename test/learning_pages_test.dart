import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_iqraa/app/app.dart';
import 'package:quran_iqraa/app/app_settings.dart';
import 'package:quran_iqraa/audio/ayah_files.dart';
import 'package:quran_iqraa/audio/reciters.dart';
import 'package:quran_iqraa/audio/reciters_cubit.dart';
import 'package:quran_iqraa/library/stories.dart';
import 'package:quran_iqraa/library/tajweed_guide.dart';
import 'package:quran_iqraa/mushaf/mushaf_index.dart';
import 'package:quran_iqraa/mushaf/riwaya.dart';
import 'package:quran_iqraa/screens/home_page.dart';
import 'package:quran_iqraa/screens/reader_page.dart';
import 'package:quran_iqraa/sdk/mushaf_sdk.dart';
import 'package:quran_iqraa/voice/voice_model_cubit.dart';

import 'fakes.dart';

/// Its downloads are told by the test.
class _Model extends VoiceModelCubit {
  _Model(super.store, super.folder);

  void tell(VoiceModelStatus status) =>
      emit(VoiceModelState(status: status, noticeSeen: true));
}

void main() {
  late FakeMushafSdk sdk;
  late FakeAudio audio;
  late FakeEar ear;
  late _Model model;

  Future<void> start(
    WidgetTester tester, {
    String language = 'ar',
    Size size = const Size(390, 844),
    double textScale = 1,
    Riwaya riwaya = Riwaya.hafs,
  }) async {
    tester.view
      ..physicalSize = size * 2
      ..devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    sdk.available = Riwaya.values.toSet();
    final store = await emptyStore({
      'mushaf_settings': jsonEncode({'riwaya': riwaya.name}),
    });
    audio = FakeAudio();
    model = _Model(store, Directory('.'));
    await tester.pumpWidget(
      QuranApp(
        store: store,
        settings: AppSettingsCubit(store)..selectLanguage(language),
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
        voiceModel: model,
        ear: ear,
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() {
    sdk = FakeMushafSdk();
    ear = FakeEar();
    // What a test before this one waited for never comes in its own time.
    rootBundle.clear();
  });

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester, String section) async {
    await tester.tap(find.text(section));
    await tester.pumpAndSettle();
  }

  group('what is written', () {
    setUp(TestWidgetsFlutterBinding.ensureInitialized);

    test('every rule has its words, letters and examples', () async {
      final chapters = await loadTajweed();
      final lessons = [for (final c in chapters) ...c.lessons];
      expect(lessons, hasLength(50));
      for (final lesson in lessons) {
        expect(lesson.textAr, isNotEmpty, reason: lesson.titleAr);
        expect(lesson.textEn.length, lesson.textAr.length);
        expect(lesson.letters, isNotEmpty);
        expect(lesson.examples, isNotEmpty, reason: lesson.titleAr);
      }
    });

    test('every story has words, and words of the Quran', () async {
      final prophets = await loadStories();
      expect(prophets, hasLength(25));
      for (final prophet in prophets) {
        expect(prophet.stories, isNotEmpty);
        for (final story in prophet.stories) {
          expect(story.parts.where((p) => p.quran != null), isNotEmpty);
          for (final part in story.parts) {
            expect(
              part.quran != null || part.ar.isNotEmpty && part.en.isNotEmpty,
              true,
              reason: story.titleAr,
            );
          }
        }
      }
    });
  });

  testWidgets('a rule opens on its page, and its example is heard', (
    tester,
  ) async {
    await start(tester);
    await open(tester, 'التجويد');
    await tap(tester, find.text('الإظهار الحلقي'));
    expect(find.text('الحروف'), findsOneWidget);
    await tap(tester, find.byTooltip('استمع إلى الآية').first);
    expect(audio.clip!.reciter, tajweedTeacher);
    expect(audio.clip!.step.basmala, false);
    expect(find.byTooltip('إيقاف مؤقت'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(audio.playing, false);
  });

  testWidgets('the next rule follows, and the one before', (tester) async {
    await start(tester);
    await open(tester, 'التجويد');
    await tap(tester, find.text('الإظهار الحلقي'));
    await tap(tester, find.text('التالي'));
    expect(find.text('الإظهار الحلقي'), findsNothing);
    await tap(tester, find.text('السابق'));
    expect(find.text('الإظهار الحلقي'), findsOneWidget);
  });

  testWidgets('examples are heard in every riwaya', (tester) async {
    await start(tester, riwaya: Riwaya.warsh);
    await open(tester, 'التجويد');
    await tap(tester, find.text('الإظهار الحلقي'));
    await tap(tester, find.byTooltip('استمع إلى الآية').first);
    expect(audio.playing, true);
  });

  testWidgets('a story opens on its page, and is heard and read on', (
    tester,
  ) async {
    await start(tester);
    await open(tester, 'القصص');
    await tap(tester, find.text('خلق آدم وتعليمه الأسماء'));
    expect(find.text('آدم عليه السلام'), findsOneWidget);
    expect(find.textContaining('أخبر الله الملائكة'), findsOneWidget);
    await tap(tester, find.byTooltip('استمع إلى الآية'));
    expect(audio.clip!.step.ayah, const AyahRef(2, 32));
    await tap(tester, find.text('التالي'));
    expect(find.text('إبليس والشجرة'), findsOneWidget);
  });

  testWidgets('a story opens the Mushaf at its ayah', (tester) async {
    await start(tester);
    await open(tester, 'القصص');
    await tap(tester, find.text('خلق آدم وتعليمه الأسماء'));
    await tap(tester, find.byTooltip('افتحها في المصحف'));
    expect(find.byType(ReaderPage), findsOneWidget);
  });

  group('while the Mushaf downloads', () {
    setUp(() => sdk.downloading = StreamController());

    Future<void> tell(WidgetTester tester, SdkSetup setup) async {
      sdk.downloading!.add(setup);
      await tester.pumpAndSettle();
    }

    testWidgets('a story is read, and is not cut at the end', (tester) async {
      await start(tester);
      expect(find.text('قصة أخرى'), findsNothing);
      await tell(tester, const SdkPreparing(0.3));
      expect(find.text('خلق آدم وتعليمه الأسماء'), findsOneWidget);
      expect(find.textContaining('30%'), findsOneWidget);
      expect(find.text('ابدأ'), findsNothing);
      await tester.tap(find.text('قصة أخرى'));
      await tester.pumpAndSettle();
      expect(find.text('إبليس والشجرة'), findsOneWidget);
      await tell(tester, const SdkPreparing(0.9));
      expect(find.text('إبليس والشجرة'), findsOneWidget);
      await tell(tester, const SdkReady());
      expect(find.byType(HomePage), findsNothing);
      expect(find.text('إبليس والشجرة'), findsOneWidget);
      await tester.tap(find.text('ابدأ'));
      await tester.pumpAndSettle();
      expect(find.byType(HomePage), findsOneWidget);
    });

    testWidgets('a usual start goes right in', (tester) async {
      await start(tester);
      await tell(tester, const SdkReady());
      expect(find.byType(HomePage), findsOneWidget);
    });

    testWidgets('a download that fails keeps its story', (tester) async {
      await start(tester);
      await tell(tester, const SdkPreparing(0.3));
      await tester.tap(find.text('قصة أخرى'));
      final cut = sdk.downloading!;
      sdk.downloading = StreamController();
      cut.add(const SdkFailed());
      await tester.pumpAndSettle();
      expect(find.text('إبليس والشجرة'), findsNothing);
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      await tell(tester, const SdkPreparing(0.1));
      expect(find.text('إبليس والشجرة'), findsOneWidget);
    });

    for (final language in ['ar', 'en']) {
      testWidgets('small phones with large letters have room ($language)', (
        tester,
      ) async {
        await start(
          tester,
          language: language,
          size: const Size(320, 568),
          textScale: 1.5,
        );
        await tell(tester, const SdkPreparing(0.3));
        expect(tester.takeException(), null);
        await tell(tester, const SdkReady());
        expect(tester.takeException(), null);
      });
    }
  });

  testWidgets('a story is read while the voice model downloads, and the '
      'microphone waits', (tester) async {
    await start(tester);
    model.tell(const VoiceModelMissing());
    await tester.tap(find.byTooltip('البحث بالصوت'));
    await tester.pumpAndSettle();
    expect(find.text('قصة أخرى'), findsNothing);
    model.tell(const VoiceModelDownloading(0.5));
    await tester.pumpAndSettle();
    expect(find.text('خلق آدم وتعليمه الأسماء'), findsOneWidget);
    expect(find.textContaining('50%'), findsOneWidget);
    model.tell(
      VoiceModelReady(VoiceModelFiles(spectrum: File('a'), reader: File('b'))),
    );
    await tester.pumpAndSettle();
    expect(ear.opened, 0);
    await tester.tap(find.text('ابدأ'));
    await tester.pumpAndSettle();
    expect(ear.opened, 1);
  });

  testWidgets('a cancelled download leaves no story', (tester) async {
    await start(tester);
    model.tell(const VoiceModelMissing());
    await tester.tap(find.byTooltip('البحث بالصوت'));
    await tester.pumpAndSettle();
    model.tell(const VoiceModelDownloading(0.5));
    await tester.pumpAndSettle();
    model.tell(const VoiceModelMissing());
    await tester.pumpAndSettle();
    expect(find.text('قصة أخرى'), findsNothing);
  });

  for (final language in ['ar', 'en']) {
    testWidgets('small phones with large letters have room ($language)', (
      tester,
    ) async {
      await start(
        tester,
        language: language,
        size: const Size(320, 700),
        textScale: 1.5,
      );
      final ar = language == 'ar';
      await open(tester, ar ? 'القصص' : 'Stories');
      await tester.tap(
        find.text(ar ? 'خلق آدم وتعليمه الأسماء' : 'The creation of Adam'),
      );
      await tester.pumpAndSettle();
      await tap(tester, find.text(ar ? 'التالي' : 'Next'));
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await open(tester, ar ? 'التجويد' : 'Tajweed');
      await tap(tester, find.byIcon(Icons.chevron_right_rounded).first);
      await tap(tester, find.text(ar ? 'التالي' : 'Next'));
      expect(tester.takeException(), null);
    });
  }
}
