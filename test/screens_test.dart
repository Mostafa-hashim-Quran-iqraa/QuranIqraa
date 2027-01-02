import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:quran_iqraa/app/app.dart';
import 'package:quran_iqraa/app/app_settings.dart';
import 'package:quran_iqraa/app/strings.dart';
import 'package:quran_iqraa/audio/ayah_files.dart';
import 'package:quran_iqraa/audio/recitation_audio.dart';
import 'package:quran_iqraa/audio/reciters_cubit.dart';
import 'package:quran_iqraa/mushaf/mushaf_index.dart';
import 'package:quran_iqraa/mushaf/mushaf_settings.dart';
import 'package:quran_iqraa/screens/privacy_page.dart';
import 'package:quran_iqraa/screens/reader_page.dart' show ReaderPage;
import 'package:quran_iqraa/voice/phoneme_index.dart';
import 'package:quran_iqraa/voice/recitation_follower.dart';
import 'package:quran_iqraa/voice/voice_ear.dart';
import 'package:quran_iqraa/voice/voice_model_cubit.dart';

import 'fakes.dart';

void main() {
  late FakeMushafSdk sdk;
  late FakeAudio audio;
  late FakeEar ear;
  final pubspec = File('pubspec.yaml');
  late VoiceModelCubit voiceModel;
  var online = true;

  Future<void> start(
    WidgetTester tester, {
    String language = 'ar',
    Size size = const Size(390, 844),
    bool withModel = true,
  }) async {
    tester.view
      ..physicalSize = size * 2
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final store = await emptyStore();
    audio = FakeAudio();
    ear = FakeEar();
    voiceModel = VoiceModelCubit(
      store,
      Directory('.'),
      // Any file that is there will do.
      files: List.filled(
        2,
        VoiceFile('pubspec.yaml', withModel ? pubspec.lengthSync() : 5),
      ),
    );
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
            (_) async => online
                ? http.Response.bytes(utf8.encode(jsonEncode(recitations)), 200)
                : throw http.ClientException('no'),
          ),
        ),
        voiceModel: voiceModel,
        ear: ear,
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() {
    sdk = FakeMushafSdk();
    online = true;
    PackageInfo.setMockInitialValues(
      appName: '',
      packageName: '',
      version: '1.3.0',
      buildNumber: '6',
      buildSignature: '',
    );
  });

  Future<void> openReader(WidgetTester tester) async {
    await tester.tap(find.text('سورة البقرة'));
    await tester.pumpAndSettle();
  }

  testWidgets('a failed setup is tried again', (tester) async {
    sdk.failsOnce = true;
    await start(tester);
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('سورة البقرة'), findsOneWidget);
  });

  testWidgets('a setup that failed while the phone was locked goes on', (
    tester,
  ) async {
    sdk.failsOnce = true;
    await start(tester);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(find.text('سورة البقرة'), findsOneWidget);
  });

  /// True when the app took it, and the phone's volume stays as it is.
  Future<bool> press(WidgetTester tester, LogicalKeyboardKey key) async {
    final taken = await tester.sendKeyDownEvent(key);
    await tester.sendKeyUpEvent(key);
    await tester.pump(const Duration(seconds: 1));
    return taken;
  }

  testWidgets('the volume keys turn the page, without a setting', (
    tester,
  ) async {
    await start(tester);
    await openReader(tester);
    expect(await press(tester, LogicalKeyboardKey.audioVolumeDown), true);
    expect(sdk.turned, [3]);
    expect(await press(tester, LogicalKeyboardKey.audioVolumeUp), true);
    expect(sdk.turned, [3, 2]);
    // As by hand: the bars go.
    expect(find.byTooltip('المكتبة الصوتية').hitTestable(), findsNothing);
  });

  testWidgets('the volume keys are the volume while it recites', (
    tester,
  ) async {
    await start(tester);
    await openReader(tester);
    await tester.tap(find.byTooltip('تشغيل'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(await press(tester, LogicalKeyboardKey.audioVolumeDown), false);
    expect(sdk.turned, isEmpty);
    await tester.tap(find.byTooltip('إيقاف مؤقت'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(await press(tester, LogicalKeyboardKey.audioVolumeDown), true);
    expect(sdk.turned, [3]);
  });

  testWidgets('the volume keys turn the page whatever has the focus', (
    tester,
  ) async {
    await start(tester);
    await openReader(tester);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    expect(await press(tester, LogicalKeyboardKey.audioVolumeDown), true);
    // Under a sheet the page does not move.
    sdk.onTap!();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('عرض المصحف'));
    await tester.pumpAndSettle();
    expect(await press(tester, LogicalKeyboardKey.audioVolumeDown), false);
    expect(sdk.turned, [3]);
  });

  testWidgets('the volume keys are left alone when it is off, and outside', (
    tester,
  ) async {
    await start(tester);
    expect(await press(tester, LogicalKeyboardKey.audioVolumeDown), false);
    await openReader(tester);
    tester
        .element(find.byType(ReaderPage))
        .read<AppSettingsCubit>()
        .turnWithVolumeKeys(false);
    expect(await press(tester, LogicalKeyboardKey.audioVolumeDown), false);
    expect(sdk.turned, isEmpty);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(await press(tester, LogicalKeyboardKey.audioVolumeDown), false);
  });

  testWidgets('reading: the page is kept, a tap shows the bars', (
    tester,
  ) async {
    await start(tester);
    await openReader(tester);
    expect(find.text('صفحة 2 · الجزء 1'), findsOneWidget);
    sdk.onPage!(50);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    // By hand: the bars went away.
    expect(find.byTooltip('المكتبة الصوتية').hitTestable(), findsNothing);
    sdk.onTap!();
    await tester.pumpAndSettle();
    expect(find.byTooltip('المكتبة الصوتية').hitTestable(), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('أكمل القراءة'), findsOneWidget);
    expect(find.text('سورة آل عمران'), findsWidgets);
  });

  testWidgets('on its side the page fills the width, and moves', (
    tester,
  ) async {
    await start(tester);
    await openReader(tester);
    sdk.onPage!(50);
    tester.view.physicalSize =
        const Size(800, 390) * tester.view.devicePixelRatio;
    await tester.pumpAndSettle(const Duration(seconds: 1));
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
    expect(scroll.position.maxScrollExtent, greaterThan(800));
    scroll.position.jumpTo(300);
    sdk.onPage!(51);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(scroll.position.pixels, 0);
    sdk.onTap!();
    await tester.pumpAndSettle();
    expect(find.textContaining('صفحة 51'), findsOneWidget);
  });

  testWidgets('a pressed ayah is saved, and plays', (tester) async {
    await start(tester);
    await openReader(tester);
    sdk.onAyahPressed!(
      const AyahRef(2, 3),
      null,
      const Rect.fromLTWH(100, 400, 40, 20),
    );
    await tester.pumpAndSettle();
    expect(find.text('البقرة، آية 3'), findsOneWidget);
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(sdk.bookmarks, [const AyahRef(2, 3)]);
    sdk.onAyahPressed!(
      const AyahRef(2, 3),
      null,
      const Rect.fromLTWH(0, 0, 40, 20),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('تشغيل'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(sdk.highlighted, const AyahRef(2, 3));
  });

  testWidgets('a mistake on a word is marked, heard and corrected', (
    tester,
  ) async {
    await start(tester);
    await openReader(tester);
    const word = WordRef(AyahRef(2, 3), 1, 'ٱلَّذِينَ');
    sdk.onAyahPressed!(word.ayah, word, const Rect.fromLTWH(100, 400, 40, 20));
    await tester.pumpAndSettle();
    await tester.tap(find.text('خطأ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الميم الساكنة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الإخفاء الشفوي'));
    await tester.pumpAndSettle();
    expect(sdk.mistakes, {'2:3:1'});

    sdk.onMistake!(word);
    await tester.pumpAndSettle();
    expect(find.text('الميم الساكنة، الإخفاء الشفوي'), findsOneWidget);
    await tester.tap(find.text('استمع إلى الآية'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(audio.clip!.step.ayah, word.ayah);
    expect(audio.next!(audio.clip!), isNull);
    await tester.tap(find.text('صحّحت الخطأ'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(sdk.mistakes, isEmpty);
    audio.finishClip();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('إغلاق'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الأخطاء'));
    await tester.pumpAndSettle();
    expect(find.text('ما شاء الله، صُحّحت كل الأخطاء'), findsOneWidget);
    await tester.tap(find.text('صُحّحت (1)'));
    await tester.pumpAndSettle();
    expect(find.text('الميم الساكنة، الإخفاء الشفوي'), findsOneWidget);
  });

  testWidgets('the page follows the recitation, not a reader who left it', (
    tester,
  ) async {
    await start(tester);
    await openReader(tester);
    await tester.tap(find.byTooltip('تشغيل'));
    await tester.pump(const Duration(milliseconds: 300));
    // The basmala, the four ayahs, then the next surah.
    for (var i = 0; i < 5; i++) {
      audio.finishClip();
      await tester.pump();
    }
    expect(sdk.turned, [50]);
    sdk.onPage!(1);
    await tester.pump();
    audio
      ..finishClip()
      ..finishClip();
    await tester.pump(const Duration(seconds: 1));
    expect(sdk.turned, [50]);
  });

  testWidgets('being offline says so', (tester) async {
    await start(tester);
    await openReader(tester);
    await tester.tap(find.byTooltip('تشغيل'));
    await tester.pump(const Duration(milliseconds: 300));
    audio.fail(RecitationProblem.offline);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('لا يوجد اتصال'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 1));
  });

  testWidgets('the display sheet changes the page behind it at once', (
    tester,
  ) async {
    await start(tester);
    await openReader(tester);
    await tester.tap(find.byTooltip('عرض المصحف'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('داكن'));
    await tester.pumpAndSettle();
    expect(sdk.shown.night, true);
    await tester.tap(find.byTooltip('تكبير الخط'));
    await tester.pumpAndSettle();
    expect(sdk.shown.fontStep, 1);
  });

  testWidgets('the Mushaf settings preview, and wait for "apply"', (
    tester,
  ) async {
    await start(tester);
    await openReader(tester);
    final before = sdk.shown;
    Future<void> open() async {
      await tester.tap(find.byTooltip('عرض المصحف'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('الرواية والألوان وباقي الإعدادات'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('الألوان'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('رملي'));
      await tester.pumpAndSettle();
    }

    await open();
    expect(sdk.preview.light, lightPresets[3].colors);
    expect(sdk.shown, before);
    await tester.tap(find.byType(BackButton).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('تجاهل'));
    await tester.pumpAndSettle();
    expect(sdk.shown, before);

    await open();
    await tester.tap(find.widgetWithText(FilledButton, 'تطبيق'));
    await tester.pumpAndSettle();
    expect(sdk.shown.light, lightPresets[3].colors);
  });

  testWidgets('the library waits for the list of the reciters', (tester) async {
    online = false;
    await start(tester);
    await tester.tap(find.byTooltip('المكتبة الصوتية'));
    await tester.pumpAndSettle();
    expect(find.text('محمود علي البنا'), findsNothing);
    online = true;
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('محمود علي البنا'), findsOneWidget);
    await tester.ensureVisible(find.text('ورش'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ورش'));
    await tester.pumpAndSettle();
    expect(find.text('محمود علي البنا'), findsNothing);
    expect(find.text('ياسين الجزائري'), findsOneWidget);
  });

  for (final language in ['ar', 'en']) {
    for (final size in const [Size(320, 568), Size(844, 390)]) {
      testWidgets(
        '$language fits ${size.width.round()} × ${size.height.round()}',
        (tester) async {
          final ar = language == 'ar';
          await start(tester, language: language, size: size);
          Future<void> go(Finder finder) async {
            await tester.tap(finder.first);
            await tester.pumpAndSettle();
          }

          Future<void> back() async {
            await go(find.byType(BackButton));
          }

          await go(find.text(ar ? 'الأجزاء' : 'Juz'));
          await go(find.text(ar ? 'المرجعيات' : 'Bookmarks'));
          await go(find.text(ar ? 'الأخطاء' : 'Mistakes'));
          await go(find.byTooltip(ar ? 'الإعدادات' : 'Settings'));
          final about = find.text(ar ? 'عن إقراء' : 'About Iqraa');
          await tester.scrollUntilVisible(about, 200);
          await tester.ensureVisible(about);
          await tester.pumpAndSettle();
          await go(about);
          await tester.drag(find.byType(ListView).last, const Offset(0, -900));
          await tester.pumpAndSettle();
          await back();
          final version = find.text('1.3.0 (6)');
          await tester.scrollUntilVisible(version, 200);
          expect(version, findsOneWidget);
          await tester.drag(find.byType(ListView).last, const Offset(0, 2000));
          await tester.pumpAndSettle();
          final privacy = find.text(ar ? 'سياسة الخصوصية' : 'Privacy policy');
          await tester.scrollUntilVisible(privacy, 200);
          await tester.ensureVisible(privacy);
          await tester.pumpAndSettle();
          await go(privacy);
          expect(find.byType(PrivacyPage), findsOneWidget);
          await tester.drag(find.byType(ListView).last, const Offset(0, -900));
          await tester.pumpAndSettle();
          await back();
          await tester.drag(find.byType(ListView).last, const Offset(0, 2000));
          await tester.pumpAndSettle();
          await go(find.text(ar ? 'إعدادات المصحف' : 'Mushaf settings'));
          for (final tab
              in ar
                  ? ['الألوان', 'الخط', 'الإطارات']
                  : ['Colours', 'Text', 'Frames']) {
            await go(find.text(tab));
          }
          await back();
          await back();
          await go(find.byTooltip(ar ? 'المكتبة الصوتية' : 'Audio library'));
          await go(find.byTooltip(ar ? 'تحميل السور' : 'Download surahs'));
          await back();
          await back();
          await go(find.byIcon(Icons.menu_book_rounded));
          await go(find.byTooltip(ar ? 'المشغّل' : 'Player'));
          await go(find.byTooltip(ar ? 'إعدادات التكرار' : 'Repeat'));
          await go(find.byType(Switch));
          expect(tester.takeException(), null);
        },
      );
    }
  }

  Future<void> speak(WidgetTester tester) async {
    await tester.tap(find.byTooltip('البحث بالصوت'));
    await tester.pumpAndSettle();
  }

  VoiceMatch match(int surah, int ayah) =>
      VoiceMatch(ayah: AyahRef(surah, ayah), from: 1, to: 1, differences: 0);

  testWidgets('voice search: the notice, then the download', (tester) async {
    await start(tester, withModel: false);
    await speak(tester);
    expect(find.text(S.voiceNoticeAr), findsOneWidget);
    await tester.tap(find.text('فهمت'));
    await tester.pumpAndSettle();
    expect(find.text('يحتاج إلى التحميل مرة واحدة'), findsOneWidget);
    expect(ear.opened, 0);
  });

  testWidgets('voice search opens the only place there is', (tester) async {
    await start(tester);
    voiceModel.acceptNotice();
    await speak(tester);
    ear.events
      ..add(const VoiceListening())
      ..add(VoiceHeard(VoiceMatches([match(2, 3)], sure: true)));
    await tester.pumpAndSettle();
    expect(sdk.highlighted, const AyahRef(2, 3));
    expect(ear.open, isFalse);
  });

  testWidgets('voice search lists the places to choose from', (tester) async {
    await start(tester);
    voiceModel.acceptNotice();
    // From the search page this time.
    await tester.tap(find.byIcon(Icons.search_rounded));
    await tester.pumpAndSettle();
    await speak(tester);
    ear.events
      ..add(const VoiceListening())
      ..add(VoiceHeard(VoiceMatches([match(2, 1), match(3, 1)])));
    await tester.pumpAndSettle();
    await tester.tap(find.text('انتهيت'));
    await tester.pump();
    expect(ear.finished, isTrue);
    ear.events.add(const VoiceHeard(VoiceMatches([]), last: true));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('آل عمران، آية 1'));
    await tester.pumpAndSettle();
    expect(sdk.highlighted, const AyahRef(3, 1));
  });

  testWidgets('voice search without the microphone can be tried again', (
    tester,
  ) async {
    await start(tester);
    voiceModel.acceptNotice();
    await speak(tester);
    ear.events.add(const VoiceFailed(VoiceProblem.notAllowed));
    await tester.pumpAndSettle();
    expect(find.text('يحتاج التطبيق إلى إذن الميكروفون'), findsOneWidget);
    await tester.tap(find.text('اقرأ مرة أخرى'));
    await tester.pumpAndSettle();
    expect(ear.opened, 2);
  });

  Future<void> review(WidgetTester tester) async {
    voiceModel.acceptNotice();
    await openReader(tester);
    await tester.tap(find.byTooltip('مراجعة بالصوت'));
    await tester.pumpAndSettle();
    ear.events.add(const VoiceListening());
    await tester.pumpAndSettle();
  }

  const vowel = (rule: 'lahn', kind: 'vowel');
  VoiceFollowed heard(
    AyahRef? at, [
    List<ReadWord> read = const [],
    bool last = false,
  ]) => VoiceFollowed(
    FollowedStep(current: at == null ? null : ReadWord(at, 1), read: read),
    last: last,
  );

  testWidgets('a review marks the word that is read, and the mistakes', (
    tester,
  ) async {
    await start(tester);
    await review(tester);
    expect(ear.followed, [const AyahRef(2, 1)]);
    expect(sdk.hidden, isEmpty);
    ear.events.add(heard(const AyahRef(2, 1)));
    await tester.pumpAndSettle();
    expect(sdk.reading, '2:1:1');

    ear.events.add(
      heard(const AyahRef(2, 3), const [
        ReadWord(AyahRef(2, 1), 1, {vowel}),
        ReadWord(AyahRef(2, 2), 1, {vowel}),
      ]),
    );
    await tester.pumpAndSettle();
    expect(sdk.mistakes, {'2:1:1', '2:2:1'});
    expect(find.text('خطآن'), findsOneWidget);

    // One is read again, and right.
    ear.events.add(
      heard(const AyahRef(2, 3), const [ReadWord(AyahRef(2, 1), 1)]),
    );
    await tester.pumpAndSettle();
    expect(sdk.mistakes, {'2:2:1'});

    await tester.tap(find.byTooltip('إنهاء المراجعة'));
    await tester.pump();
    expect(ear.finished, isTrue);
    ear.events.add(heard(null, const [ReadWord(AyahRef(2, 3), 1)], true));
    await tester.pumpAndSettle();
    expect(ear.open, isFalse);
    expect(sdk.reading, isNull);
    expect(find.text('سُجّل خطأ واحد في تبويب الأخطاء'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الأخطاء'));
    await tester.pumpAndSettle();
    expect(find.textContaining('تلقائي'), findsOneWidget);
  });

  testWidgets('a mistake that was heard is corrected only by reciting', (
    tester,
  ) async {
    await start(tester);
    await review(tester);
    ear.events.add(
      heard(null, const [
        ReadWord(AyahRef(2, 2), 1, {vowel}),
      ], true),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الأخطاء'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('صحّحت الخطأ'), findsNothing);
    await tester.tap(find.textContaining('تلقائي'));
    await tester.pumpAndSettle();
    expect(find.text('صحّحت الخطأ'), findsNothing);
    expect(find.byTooltip('حذف'), findsNothing);

    // Another review, from that ayah.
    await tester.tap(find.text('سمّعها مرة أخرى'));
    await tester.pumpAndSettle();
    expect(ear.followed.last, const AyahRef(2, 2));
    ear.events.add(const VoiceListening());
    ear.events.add(
      heard(null, const [
        ReadWord(AyahRef(2, 2), 1, {vowel}),
      ]),
    );
    await tester.pumpAndSettle();
    expect(sdk.mistakes, {'2:2:1'});
    ear.events.add(heard(null, const [ReadWord(AyahRef(2, 2), 1)], true));
    await tester.pumpAndSettle();
    expect(sdk.mistakes, isEmpty);
  });

  testWidgets('hidden words show when they are read, or asked for', (
    tester,
  ) async {
    await start(tester);
    await review(tester);
    await tester.tap(find.byTooltip('إخفاء الآيات'));
    await tester.pumpAndSettle();
    expect(sdk.hidden, containsAll(['2:1:1', '2:2:1', '2:3:1', '2:4:1']));
    ear.events.add(heard(const AyahRef(2, 1)));
    await tester.pumpAndSettle();
    expect(sdk.hidden, isNot(contains('2:1:1')));
    await tester.tap(find.text('إظهار كلمة'));
    await tester.pump();
    expect(sdk.hidden, isNot(contains('2:2:1')));
    expect(sdk.hidden, containsAll(['2:3:1', '2:4:1']));
    await tester.tap(find.byTooltip('إظهار الآيات'));
    await tester.pump();
    expect(sdk.hidden, isEmpty);
    // The app goes to the back: the microphone closes, and all shows.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(ear.open, isFalse);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  });

  testWidgets('the page turns after its last word, and follows the reader', (
    tester,
  ) async {
    await start(tester);
    await review(tester);
    ear.events.add(heard(const AyahRef(2, 4)));
    await tester.pump(const Duration(milliseconds: 500));
    expect(sdk.turned, isEmpty);
    await tester.pump(const Duration(milliseconds: 500));
    expect(sdk.turned, [3]);
    // Still the same word: the page does not go back.
    ear.events.add(heard(const AyahRef(2, 4)));
    await tester.pump();
    expect(sdk.turned, [3]);
    ear.events.add(heard(const AyahRef(2, 2)));
    await tester.pump();
    expect(sdk.turned, [3, 2]);
    // By hand, far away.
    sdk.onPage!(50);
    await tester.pumpAndSettle();
    expect(ear.followed.last, const AyahRef(3, 1));
    expect(sdk.turned, [3, 2]);
  });

  testWidgets('a review that cannot start says why', (tester) async {
    await start(tester);
    voiceModel.acceptNotice();
    await openReader(tester);
    await tester.tap(find.byTooltip('مراجعة بالصوت'));
    await tester.pumpAndSettle();
    ear.events.add(const VoiceFailed(VoiceProblem.notAllowed));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('يحتاج التطبيق إلى إذن الميكروفون'),
      findsOneWidget,
    );
    expect(find.byTooltip('مراجعة بالصوت'), findsOneWidget);
  });

  for (final language in ['ar', 'en']) {
    for (final size in const [Size(320, 568), Size(844, 390)]) {
      testWidgets('the review fits $language $size', (tester) async {
        await start(tester, language: language, size: size);
        voiceModel.acceptNotice();
        await tester.tap(find.byIcon(Icons.menu_book_rounded).first);
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.mic_rounded));
        await tester.pumpAndSettle();
        ear.events.add(const VoiceListening());
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.visibility_rounded));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
