import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_iqraa/app/app.dart';
import 'package:quran_iqraa/app/app_settings.dart';
import 'package:quran_iqraa/audio/ayah_files.dart';
import 'package:quran_iqraa/audio/recitation_audio.dart';
import 'package:quran_iqraa/mushaf/mushaf_index.dart';
import 'package:quran_iqraa/mushaf/mushaf_settings.dart';

import 'fakes.dart';

void main() {
  late FakeMushafSdk sdk;
  late FakeAudio audio;

  Future<void> start(
    WidgetTester tester, {
    String language = 'ar',
    Size size = const Size(390, 844),
  }) async {
    tester.view
      ..physicalSize = size * 2
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final store = await emptyStore();
    audio = FakeAudio();
    await tester.pumpWidget(
      QuranApp(
        store: store,
        settings: AppSettingsCubit(store)..selectLanguage(language),
        sdk: sdk,
        files: AyahFiles(Directory('nowhere')),
        audio: audio,
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() => sdk = FakeMushafSdk());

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
    await tester.tap(find.text('اسمع الآية'));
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
    expect(find.text('ما شاء الله، كل الأخطاء اتصحّحت'), findsOneWidget);
    await tester.tap(find.text('اتصحّحت (1)'));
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
    expect(find.textContaining('مفيش اتصال'), findsOneWidget);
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
          await tester.drag(find.byType(ListView).last, const Offset(0, 2000));
          await tester.pumpAndSettle();
          await go(find.text(ar ? 'إعدادات المصحف' : 'Mushaf settings'));
          for (final tab
              in ar
                  ? ['الألوان', 'الخط', 'البراويز']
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
}
