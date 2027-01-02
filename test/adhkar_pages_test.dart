import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_iqraa/app/app.dart';
import 'package:quran_iqraa/app/app_settings.dart';
import 'package:quran_iqraa/audio/ayah_files.dart';
import 'package:quran_iqraa/audio/reciters_cubit.dart';
import 'package:quran_iqraa/home/phone_widgets.dart';
import 'package:quran_iqraa/library/adhkar.dart';
import 'package:quran_iqraa/mushaf/mushaf_index.dart';
import 'package:quran_iqraa/mushaf/riwaya.dart';
import 'package:quran_iqraa/screens/adhkar_page.dart';
import 'package:quran_iqraa/screens/reader_page.dart';
import 'package:quran_iqraa/voice/voice_model_cubit.dart';

import 'fakes.dart';

void main() {
  late FakeMushafSdk sdk;
  late FakeAudio audio;
  late FakePhoneWidgets phone;

  Future<void> start(
    WidgetTester tester, {
    bool onAndroid = true,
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
        voiceModel: VoiceModelCubit(store, Directory('.')),
        ear: FakeEar(),
        widgets: onAndroid ? phone : null,
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() {
    sdk = FakeMushafSdk();
    phone = FakePhoneWidgets();
    // What a test before this one waited for never comes in its own time.
    rootBundle.clear();
  });

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> morning(WidgetTester tester) async {
    await tester.tap(find.text('الأذكار'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('أذكار الصباح'));
    await tester.pumpAndSettle();
  }

  testWidgets('a tap counts, and the dhikr ends at its number', (tester) async {
    await start(tester);
    await morning(tester);
    expect(find.text('اكتمل 0 من 18'), findsOneWidget);
    // Ayat al-Kursi, once.
    await tap(tester, find.text('0 من 1').first);
    expect(find.text('اكتمل 1 من 18'), findsOneWidget);
    // The three surahs, three times.
    await tap(tester, find.text('0 من 3').first);
    await tap(tester, find.text('1 من 3').first);
    expect(find.text('اكتمل 1 من 18'), findsOneWidget);
    await tap(tester, find.text('2 من 3').first);
    expect(find.text('اكتمل 2 من 18'), findsOneWidget);
    await tester.tap(find.byTooltip('ابدأ من جديد'));
    await tester.pumpAndSettle();
    expect(find.text('اكتمل 0 من 18'), findsOneWidget);
  });

  testWidgets('the evening has its own words and counts', (tester) async {
    await start(tester);
    await morning(tester);
    expect(find.textContaining('أَصْبَحْنَا وَأَصْبَحَ'), findsOneWidget);
    await tap(tester, find.text('0 من 1').first);
    await tester.tap(find.text('أذكار المساء'));
    await tester.pumpAndSettle();
    expect(find.text('اكتمل 0 من 15'), findsOneWidget);
    expect(find.textContaining('أَمْسَيْنَا وَأَمْسَى'), findsOneWidget);
    expect(find.textContaining('أَصْبَحْنَا وَأَصْبَحَ'), findsNothing);
  });

  testWidgets('a reminder is turned on, and off', (tester) async {
    await start(tester);
    await morning(tester);
    await tap(tester, find.text('التذكير بالأذكار'));
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(phone.reminders, {DayPart.morning: 330});
    expect(phone.asked, 1);
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(phone.reminders, isEmpty);
    expect(phone.asked, 1);
  });

  testWidgets('a phone that blocks notifications is told of', (tester) async {
    phone
      ..allowsNotifications = false
      ..reminders[DayPart.evening] = 1020;
    await start(tester);
    await morning(tester);
    await tap(tester, find.text('التذكير بالأذكار'));
    await tester.tap(find.textContaining('إشعارات التطبيق مغلقة'));
    expect(phone.settingsOpened, 1);
  });

  testWidgets('there are no reminders where the phone has none', (
    tester,
  ) async {
    await start(tester, onAndroid: false);
    await morning(tester);
    expect(find.text('التذكير بالأذكار'), findsNothing);
  });

  testWidgets('the reminder opens the adhkar of now', (tester) async {
    await start(tester);
    phone.tap!(const OpenAdhkar());
    await tester.pumpAndSettle();
    expect(find.byType(AdhkarPage), findsOneWidget);
    final cubit = tester
        .element(find.byType(AdhkarPage))
        .read<AdhkarCountsCubit>();
    final count = cubit.part == DayPart.morning ? 18 : 15;
    expect(find.text('اكتمل 0 من $count'), findsOneWidget);
  });

  testWidgets('a dua is heard from its place, and paused', (tester) async {
    await start(tester);
    await tester.tap(find.text('الأدعية'));
    await tester.pumpAndSettle();
    expect(find.text('آدم وزوجه عليهما السلام'), findsOneWidget);
    await tap(tester, find.text('الهداية والثبات'));
    // Al-Fatihah 6-7 comes first.
    expect(find.textContaining('الآيات 6-7'), findsOneWidget);
    await tester.tap(find.byTooltip('استمع إلى الآية').first);
    await tester.pump();
    expect(audio.clip!.step.ayah, const AyahRef(1, 6));
    expect(find.byTooltip('إيقاف مؤقت'), findsOneWidget);
    await tester.tap(find.byTooltip('إيقاف مؤقت'));
    await tester.pump();
    expect(audio.playing, false);
    expect(find.byTooltip('إيقاف مؤقت'), findsNothing);
  });

  testWidgets('a dua opens in the Mushaf', (tester) async {
    await start(tester);
    await tester.tap(find.text('الأدعية'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('افتحها في المصحف').first);
    await tester.pumpAndSettle();
    expect(find.byType(ReaderPage), findsOneWidget);
  });

  testWidgets('a riwaya without recitations has no button for them', (
    tester,
  ) async {
    await start(tester, riwaya: Riwaya.warsh);
    await tester.tap(find.text('الأدعية'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('استمع إلى الآية'), findsNothing);
    expect(find.byTooltip('افتحها في المصحف'), findsWidgets);
  });

  for (final language in ['ar', 'en']) {
    testWidgets('small phones with large letters have room ($language)', (
      tester,
    ) async {
      phone.reminders.addAll({DayPart.morning: 330, DayPart.evening: 1020});
      await start(
        tester,
        language: language,
        size: const Size(320, 700),
        textScale: 1.5,
      );
      final ar = language == 'ar';
      await tester.tap(find.text(ar ? 'الأذكار' : 'Adhkar'));
      await tester.pumpAndSettle();
      await tap(tester, find.text(ar ? 'التذكير بالأذكار' : 'Reminders'));
      await tester.tap(find.byTooltip(ar ? 'إغلاق' : 'Close'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text(ar ? 'الأدعية' : 'Duas'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), null);
    });
  }
}
