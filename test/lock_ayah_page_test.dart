import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_iqraa/app/theme.dart';
import 'package:quran_iqraa/home/lock_cubit.dart';
import 'package:quran_iqraa/home/lock_gallery.dart';
import 'package:quran_iqraa/home/phone_widgets.dart';
import 'package:quran_iqraa/home/widgets_cubit.dart';
import 'package:quran_iqraa/mushaf/mushaf_index.dart';
import 'package:quran_iqraa/screens/lock_ayah_page.dart';
import 'package:quran_iqraa/widgets/lock_preview.dart';

import 'fakes.dart';

void main() {
  late FakePhoneWidgets phone;
  final wallpaper = find.byType(Switch).first;
  final notice = find.byType(Switch).last;
  bool isOn(WidgetTester tester, Finder of) => tester.widget<Switch>(of).value;

  Future<void> start(
    WidgetTester tester, {
    String language = 'ar',
    Size size = const Size(390, 844),
  }) async {
    tester.view
      ..physicalSize = size * 2
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => WidgetsCubit(phone)),
          BlocProvider(create: (_) => LockCubit(phone)),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          locale: Locale(language),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const LockAyahPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> press(WidgetTester tester, String text) async {
    final finder = find.text(text);
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        150,
        scrollable: find.byType(Scrollable).first,
      );
    }
    await tester.ensureVisible(finder.first);
    await tester.pumpAndSettle();
    await tester.tap(finder.first);
    await tester.pumpAndSettle();
  }

  Future<void> turnOn(WidgetTester tester) async {
    await tester.ensureVisible(wallpaper);
    await tester.tap(wallpaper);
    await tester.pumpAndSettle();
  }

  LockFrame frame(WidgetTester tester) =>
      tester.widget<LockPreview>(find.byType(LockPreview)).frame;

  setUp(() => phone = FakePhoneWidgets());

  testWidgets('the switch opens the choices and changes no wallpaper', (
    tester,
  ) async {
    await start(tester);
    expect(find.byType(LockPreview), findsNothing);
    await turnOn(tester);
    expect(find.byType(LockPreview), findsOneWidget);
    expect(phone.applied, isEmpty);
  });

  testWidgets('the first time it warns, and cancel applies nothing', (
    tester,
  ) async {
    await start(tester);
    await turnOn(tester);
    await press(tester, 'ضعها على شاشة القفل');
    expect(find.textContaining('لا يستطيع التطبيق إعادتها'), findsOneWidget);
    await tester.tap(find.text('الإلغاء'));
    await tester.pumpAndSettle();
    expect(phone.applied, isEmpty);

    await press(tester, 'ضعها على شاشة القفل');
    await tester.tap(find.text('موافق'));
    await tester.pumpAndSettle();
    expect(phone.applied.single.background, lockGallery.first.id);
    expect(phone.lock.on, true);
  });

  testWidgets('when it is on, an edit is sent by the button only', (
    tester,
  ) async {
    phone.lock = const LockStatus(on: true);
    await start(tester);
    await press(tester, 'كبير');
    await press(tester, 'أسفل');
    expect(phone.applied, isEmpty);
    await press(tester, 'ضعها على شاشة القفل');
    // It was asked once, the first time.
    expect(find.text('الإلغاء'), findsNothing);
    expect(phone.applied.single.size, LockTextSize.large);
    expect(phone.applied.single.frame.middle, closeTo(0.78, 1e-9));
  });

  testWidgets('a wallpaper changed while the page was open is asked about', (
    tester,
  ) async {
    phone.lock = const LockStatus(on: true);
    await start(tester);
    phone.changed = true;
    await press(tester, 'ضعها على شاشة القفل');
    expect(phone.applied, isEmpty);
    await tester.tap(find.text('الإلغاء'));
    await tester.pumpAndSettle();
    expect(phone.applied, isEmpty);
    await press(tester, 'ضعها على شاشة القفل');
    await tester.tap(find.text('موافق'));
    await tester.pumpAndSettle();
    expect(phone.applied.length, 1);
  });

  testWidgets('a phone that breaks says so, and the button works again', (
    tester,
  ) async {
    phone.lock = const LockStatus(on: true);
    phone.broken = true;
    await start(tester);
    await press(tester, 'ضعها على شاشة القفل');
    expect(find.textContaining('تعذّر تغيير الخلفية'), findsOneWidget);
    await turnOn(tester);
    expect(phone.lock.on, true);
    phone.broken = false;
    await press(tester, 'ضعها على شاشة القفل');
    expect(phone.applied.length, 1);
  });

  testWidgets('a picked photo is forgotten only when the page opens', (
    tester,
  ) async {
    phone.lock = const LockStatus(on: true);
    await start(tester);
    await press(tester, 'صورتك');
    await press(tester, 'ضعها على شاشة القفل');
    await turnOn(tester);
    expect(phone.opened, 1);
  });

  testWidgets('the quick places', (tester) async {
    phone.lock = const LockStatus(on: true);
    await start(tester);
    for (final (name, middle) in [
      ('أعلى', 0.36),
      ('الوسط', 0.56),
      ('أسفل', 0.78),
    ]) {
      await press(tester, name);
      expect(frame(tester).middle, closeTo(middle, 1e-9));
    }
  });

  testWidgets('the frame is dragged, and stays inside', (tester) async {
    phone.lock = const LockStatus(on: true);
    await start(tester);
    final before = frame(tester);
    final box = find.byKey(const Key('lock-frame'));
    await tester.ensureVisible(box);
    await tester.pumpAndSettle();
    await tester.timedDrag(
      box,
      const Offset(0, -40),
      const Duration(milliseconds: 300),
    );
    await tester.pumpAndSettle();
    expect(frame(tester).top, lessThan(before.top));
    expect(frame(tester).height, closeTo(before.height, 1e-9));
    await tester.timedDrag(
      box,
      const Offset(900, 900),
      const Duration(milliseconds: 300),
    );
    await tester.pumpAndSettle();
    final after = frame(tester);
    expect(after.left + after.width, lessThanOrEqualTo(0.98 + 1e-9));
    expect(after.top + after.height, lessThanOrEqualTo(0.98 + 1e-9));
  });

  test('a corner keeps the one across from it, and the smallest size', () {
    const frame = LockFrame(0.1, 0.4, 0.8, 0.3);
    final small = frame.resized(5, 5, fromLeft: true, fromTop: true);
    expect(small.width, closeTo(0.5, 1e-9));
    expect(small.height, closeTo(0.14, 1e-9));
    expect(small.left + small.width, closeTo(0.9, 1e-9));
    expect(small.top + small.height, closeTo(0.7, 1e-9));
    final large = frame.resized(5, 5, fromLeft: false, fromTop: false);
    expect(large.left + large.width, closeTo(0.98, 1e-9));
    expect((large.left, large.top), (0.1, 0.4));
  });

  testWidgets('a photo is picked for its own background', (tester) async {
    phone.lock = const LockStatus(on: true);
    phone.pick = PhotoPick.cancelled;
    await start(tester);
    await press(tester, 'صورتك');
    await press(tester, 'ضعها على شاشة القفل');
    expect(phone.applied.single.background, lockGallery.first.id);

    phone.pick = PhotoPick.picked;
    await press(tester, 'صورتك');
    await press(tester, 'ضعها على شاشة القفل');
    expect(phone.applied.last.background, lockPhoto);
  });

  testWidgets('the lock screen\'s own picture is one press away', (
    tester,
  ) async {
    await start(tester);
    await turnOn(tester);
    await press(tester, 'صورتك');
    expect(phone.askedToRead, 0);
    await press(tester, 'ضعها على شاشة القفل');
    // It is kept, so there is nothing to warn about.
    expect(find.text('الإلغاء'), findsNothing);
    expect(phone.applied.single.background, lockPhoto);
  });

  testWidgets('it says why before it asks, and no leaves all as it was', (
    tester,
  ) async {
    phone.mayRead = false;
    await start(tester);
    await turnOn(tester);
    await press(tester, 'صورة القفل الحالية');
    expect(find.textContaining('كل الملفات'), findsOneWidget);
    expect(phone.askedToRead, 0);
    await tester.tap(find.text('الإلغاء'));
    await tester.pumpAndSettle();
    expect(phone.askedToRead, 0);

    phone.willAllow = false;
    await press(tester, 'صورة القفل الحالية');
    await tester.tap(find.text('موافق'));
    await tester.pumpAndSettle();
    expect(phone.askedToRead, 1);
    expect(find.textContaining('دون الإذن'), findsOneWidget);

    phone.willAllow = true;
    await press(tester, 'صورة القفل الحالية');
    await tester.tap(find.text('موافق'));
    await tester.pumpAndSettle();
    await press(tester, 'ضعها على شاشة القفل');
    expect(phone.applied.single.background, lockPhoto);
  });

  testWidgets('a picture with our ayah on it is not taken', (tester) async {
    phone.pick = PhotoPick.ours;
    await start(tester);
    await turnOn(tester);
    await press(tester, 'صورة القفل الحالية');
    expect(find.textContaining('عليها آية من التطبيق'), findsOneWidget);
  });

  testWidgets('one from the gallery is warned about as before', (tester) async {
    await start(tester);
    await turnOn(tester);
    await press(tester, 'اختيار من المعرض');
    await press(tester, 'ضعها على شاشة القفل');
    expect(find.text('الإلغاء'), findsOneWidget);
    expect(phone.applied, isEmpty);
  });

  testWidgets('without the permissions in the app it is not offered', (
    tester,
  ) async {
    phone.lock = const LockStatus(canTakeCurrent: false);
    await start(tester);
    await turnOn(tester);
    expect(find.text('صورة القفل الحالية'), findsNothing);
    await press(tester, 'صورتك');
    await press(tester, 'ضعها على شاشة القفل');
    expect(find.text('الإلغاء'), findsOneWidget);
    expect(find.textContaining('اخترها من المعرض'), findsOneWidget);
  });

  testWidgets('says what keeps the notification off some lock screens', (
    tester,
  ) async {
    phone.lock = const LockStatus(notice: true);
    await start(tester, size: const Size(320, 568));
    await press(tester, 'لا يظهر على شاشة القفل؟');
    expect(find.textContaining('على HONOR'), findsOneWidget);
    // Two settings on Samsung, and what the second does to other apps.
    expect(
      find.textContaining(RegExp('Cards.*Show content.*كل التطبيقات')),
      findsOneWidget,
    );
    expect(tester.takeException(), null);
    await tester.tap(find.text('إعدادات الإشعارات'));
    await tester.pumpAndSettle();
    expect(phone.settingsOpened, 1);
  });

  testWidgets('a photo that cannot be read says so', (tester) async {
    phone.lock = const LockStatus(on: true);
    phone.pick = PhotoPick.failed;
    await start(tester);
    await press(tester, 'صورتك');
    expect(find.textContaining('تعذّر فتح'), findsOneWidget);
  });

  testWidgets('changed outside: it is off, and says why', (tester) async {
    phone.lock = const LockStatus(changedOutside: true);
    await start(tester);
    expect(isOn(tester, wallpaper), false);
    expect(find.textContaining('خلفية القفل تغيّرت'), findsOneWidget);
  });

  testWidgets('a phone that does not tell has a fixed ayah only', (
    tester,
  ) async {
    phone.lock = const LockStatus(on: true, fixedOnly: true);
    await start(tester);
    await press(tester, 'كل يوم');
    expect(phone.changes, isEmpty);
    expect(find.textContaining('هذا الهاتف'), findsOneWidget);
    // The notification's still changes.
    await tester.ensureVisible(notice);
    await tester.tap(notice);
    await tester.pumpAndSettle();
    await press(tester, 'كل يوم');
    expect(phone.changes, [AyahChange.daily]);
  });

  testWidgets('another ayah is shown before it is applied', (tester) async {
    phone.lock = const LockStatus(on: true);
    await start(tester);
    await press(tester, 'آية أخرى');
    expect(phone.applied, isEmpty);
    await press(tester, 'ضعها على شاشة القفل');
    expect(phone.appliedAyahs.single, const AyahRef(2, 152));
  });

  testWidgets('off puts the photo back, and says so', (tester) async {
    phone.lock = const LockStatus(
      on: true,
      hasPhoto: true,
      settings: LockSettings(background: lockPhoto),
    );
    await start(tester);
    await turnOn(tester);
    expect(phone.stopped, 1);
    expect(find.textContaining('عادت صورتك'), findsOneWidget);
    expect(find.byType(LockPreview), findsNothing);
  });

  testWidgets('the photo is removed when it is not on the lock screen', (
    tester,
  ) async {
    phone.lock = const LockStatus(
      on: true,
      hasPhoto: true,
      settings: LockSettings(background: lockPhoto),
    );
    await start(tester);
    expect(find.text('إزالة صورتي'), findsNothing);
    await turnOn(tester);
    await press(tester, 'إزالة صورتي');
    expect(phone.photoRemoved, true);
    expect(find.text('إزالة صورتي'), findsNothing);
  });

  testWidgets('a phone that refuses says so, and stays off', (tester) async {
    phone.result = LockResult.notAllowed;
    await start(tester);
    await turnOn(tester);
    await press(tester, 'ضعها على شاشة القفل');
    expect(find.textContaining('لا يسمح'), findsOneWidget);
    expect(phone.lock.on, false);
  });

  testWidgets('the notification is on at once, and the wallpaper stays', (
    tester,
  ) async {
    await start(tester);
    expect(phone.asked, 0);
    await tester.tap(notice);
    await tester.pumpAndSettle();
    expect(phone.asked, 1);
    expect((phone.lock.notice, phone.lock.on), (true, false));
    expect(isOn(tester, notice), true);
    expect(find.byType(LockPreview), findsNothing);
    expect(phone.applied, isEmpty);
    // How often it changes is here with either.
    expect(find.text('كل يوم'), findsOneWidget);
  });

  testWidgets('both are on together, and each goes off alone', (tester) async {
    await start(tester);
    await tester.tap(notice);
    await tester.pumpAndSettle();
    await turnOn(tester);
    await press(tester, 'ضعها على شاشة القفل');
    await tester.tap(find.text('موافق'));
    await tester.pumpAndSettle();
    expect((phone.lock.notice, phone.lock.on), (true, true));

    await tester.ensureVisible(notice);
    await tester.tap(notice);
    await tester.pumpAndSettle();
    expect((phone.lock.notice, phone.lock.on), (false, true));
    expect(find.byType(LockPreview), findsOneWidget);

    await tester.tap(notice);
    await tester.pumpAndSettle();
    await turnOn(tester);
    expect((phone.lock.notice, phone.lock.on), (true, false));
    expect(isOn(tester, notice), true);
  });

  testWidgets('a refused notification stays off, and says where to allow it', (
    tester,
  ) async {
    phone.allowsNotifications = false;
    await start(tester);
    await tester.tap(notice);
    await tester.pumpAndSettle();
    expect(phone.lock.notice, false);
    expect(isOn(tester, notice), false);
    expect(find.textContaining('الإشعارات متوقفة'), findsOneWidget);
    await tester.tap(find.text('إعدادات الإشعارات'));
    await tester.pumpAndSettle();
    expect(phone.settingsOpened, 1);
  });

  testWidgets('forbidden later: it is off, and says why', (tester) async {
    phone.lock = const LockStatus(noticeForbidden: true);
    await start(tester);
    expect(find.textContaining('الإشعارات أُوقفت'), findsOneWidget);
    await press(tester, 'إعدادات الإشعارات');
    expect(phone.settingsOpened, 1);
  });

  LockPreview preview(WidgetTester tester) =>
      tester.widget<LockPreview>(find.byType(LockPreview));

  /// A picture is decoded outside the test's own time.
  Future<void> decoded(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a picture with no room up or down lets the page scroll', (
    tester,
  ) async {
    phone.lock = const LockStatus(on: true);
    await start(tester);
    final picture = find.byKey(const Key('lock-picture'));
    await tester.ensureVisible(picture);
    await decoded(tester);
    final before = tester.getTopLeft(picture);
    final up = before.dy > 200 ? -100.0 : 100.0;

    await tester.dragFrom(before + const Offset(140, 180), Offset(0, up));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(picture).dy, isNot(before.dy));
    expect(preview(tester).crop, const LockCrop());

    // Sideways there is room.
    await tester.timedDragFrom(
      tester.getTopLeft(picture) + const Offset(140, 180),
      const Offset(60, 0),
      const Duration(milliseconds: 200),
    );
    await tester.pumpAndSettle();
    expect(preview(tester).crop.x, lessThan(0.5));
  });

  testWidgets('the picture grows between two fingers, and is dragged', (
    tester,
  ) async {
    phone.lock = const LockStatus(on: true);
    await start(tester);
    final picture = find.byKey(const Key('lock-picture'));
    await tester.ensureVisible(picture);
    await decoded(tester);
    expect(preview(tester).crop, const LockCrop());

    // Under the clock and over the ayah's frame.
    final at = tester.getTopLeft(picture) + const Offset(140, 180);
    final one = await tester.startGesture(at - const Offset(20, 0));
    final two = await tester.startGesture(at + const Offset(20, 0));
    // The first of the moves only says that it began: from 60 apart to 120.
    await one.moveBy(const Offset(-20, 0));
    await two.moveBy(const Offset(60, 0));
    await one.up();
    await two.up();
    await tester.pumpAndSettle();
    final grown = preview(tester).crop;
    expect(grown.zoom, closeTo(2, 0.05));

    await tester.timedDragFrom(
      at,
      const Offset(60, 0),
      const Duration(milliseconds: 200),
    );
    await tester.pumpAndSettle();
    expect(preview(tester).crop.x, lessThan(grown.x));
    expect(preview(tester).crop.zoom, grown.zoom);
    expect(phone.applied, isEmpty);

    final last = preview(tester).crop;
    await press(tester, 'ضعها على شاشة القفل');
    expect(phone.applied.single.crop, last);
  });

  testWidgets('another picture begins uncut', (tester) async {
    phone.lock = const LockStatus(
      on: true,
      settings: LockSettings(crop: LockCrop(zoom: 3, x: 0.2)),
    );
    await start(tester);
    expect(preview(tester).crop.zoom, 3);
    await press(tester, 'صورتك');
    expect(preview(tester).crop, const LockCrop());
  });

  group('the crop', () {
    const screen = Size(1000, 2000);

    // The same numbers as in LockScreenTest.kt.
    test('covers the screen from its middle, as the wallpaper does', () {
      Rect place(LockCrop crop, double width, double height) =>
          crop.place(Size(width, height), screen);
      expect(
        place(const LockCrop(), 2000, 1000),
        const Rect.fromLTWH(-1500, 0, 4000, 2000),
      );
      expect(
        place(const LockCrop(), 1000, 3000),
        const Rect.fromLTWH(0, -500, 1000, 3000),
      );
      expect(
        place(const LockCrop(zoom: 2, x: -1, y: 9), 1000, 2000),
        const Rect.fromLTWH(0, -2000, 2000, 4000),
      );
    });

    test('what is under the fingers stays there', () {
      const picture = Size(1000, 2000);
      const crop = LockCrop(zoom: 2);
      const from = Offset(300, 900);
      const to = Offset(350, 950);
      Offset under(LockCrop crop, Offset at) {
        final place = crop.place(picture, screen);
        return (at - place.topLeft) / place.width;
      }

      final after = crop.moved(picture, screen, from: from, to: to, by: 1.3);
      expect(after.zoom, closeTo(2.6, 1e-9));
      expect((under(after, to) - under(crop, from)).distance, closeTo(0, 1e-9));
    });

    test('it leaves no gap, and does not go on past the edge', () {
      const picture = Size(1000, 2000);
      final far = const LockCrop(
        zoom: 2,
      ).moved(picture, screen, from: Offset.zero, to: const Offset(9000, 9000));
      expect((far.x, far.y), (0.25, 0.25));
      final small = far.moved(
        picture,
        screen,
        from: Offset.zero,
        to: Offset.zero,
        by: 0.01,
      );
      expect(small, const LockCrop());
      expect(
        far
            .moved(picture, screen, from: Offset.zero, to: Offset.zero, by: 99)
            .zoom,
        LockCrop.mostZoom,
      );
    });
  });

  test('every picture is credited, and they are small together', () {
    final credits = File('assets/lock/CREDITS.txt').readAsStringSync();
    for (final picture in lockGallery) {
      expect(credits, contains('(${picture.id}.webp)'));
    }
    final files = Directory('assets/lock').listSync().whereType<File>();
    expect(files, hasLength(lockGallery.length + 1));
    final size = files.fold(0, (size, file) => size + file.lengthSync());
    expect(size, lessThan(5000000));
  });

  test('every picture is there, and the first is the same in Kotlin', () {
    for (final picture in lockGallery) {
      expect(File(picture.asset).existsSync(), true, reason: picture.id);
    }
    expect(const LockSettings().background, lockGallery.first.id);
    expect(
      File('android/app/src/main/kotlin/com/iqraa/quran/widgets/LockScreen.kt')
          .readAsStringSync(),
      contains('const val FIRST = "${lockGallery.first.id}"'),
    );
  });

  for (final language in ['ar', 'en']) {
    for (final size in const [Size(320, 568), Size(390, 844)]) {
      testWidgets('the page fits $language $size', (tester) async {
        phone.lock = const LockStatus(on: true, hasPhoto: true);
        await start(tester, language: language, size: size);
        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -2000),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), null);
      });
    }
  }
}
