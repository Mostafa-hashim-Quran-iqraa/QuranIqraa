import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_iqraa/app/theme.dart';
import 'package:quran_iqraa/home/lock_cubit.dart';
import 'package:quran_iqraa/home/phone_widgets.dart';
import 'package:quran_iqraa/home/widgets_cubit.dart';
import 'package:quran_iqraa/mushaf/mushaf_index.dart';
import 'package:quran_iqraa/screens/lock_ayah_page.dart';
import 'package:quran_iqraa/widgets/lock_preview.dart';

import 'fakes.dart';

void main() {
  late FakePhoneWidgets phone;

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
    await tester.tap(find.byType(Switch));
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
    await press(tester, 'حطّها على شاشة القفل');
    expect(find.textContaining('مش هنقدر نرجّعها'), findsOneWidget);
    await tester.tap(find.text('الإلغاء'));
    await tester.pumpAndSettle();
    expect(phone.applied, isEmpty);

    await press(tester, 'حطّها على شاشة القفل');
    await tester.tap(find.text('موافق'));
    await tester.pumpAndSettle();
    expect(phone.applied.single.background, LockBackground.green);
    expect(phone.lock.on, true);
  });

  testWidgets('when it is on, an edit is sent by the button only', (
    tester,
  ) async {
    phone.lock = const LockStatus(on: true);
    await start(tester);
    await press(tester, 'كبير');
    await press(tester, 'تحت');
    expect(phone.applied, isEmpty);
    await press(tester, 'حطّها على شاشة القفل');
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
    await press(tester, 'حطّها على شاشة القفل');
    expect(phone.applied, isEmpty);
    await tester.tap(find.text('الإلغاء'));
    await tester.pumpAndSettle();
    expect(phone.applied, isEmpty);
    await press(tester, 'حطّها على شاشة القفل');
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
    await press(tester, 'حطّها على شاشة القفل');
    expect(find.textContaining('مقدرناش نغيّر الخلفية'), findsOneWidget);
    await turnOn(tester);
    expect(phone.lock.on, true);
    phone.broken = false;
    await press(tester, 'حطّها على شاشة القفل');
    expect(phone.applied.length, 1);
  });

  testWidgets('a picked photo is forgotten only when the page opens', (
    tester,
  ) async {
    phone.lock = const LockStatus(on: true);
    await start(tester);
    await press(tester, 'صورتك');
    await press(tester, 'حطّها على شاشة القفل');
    await turnOn(tester);
    expect(phone.opened, 1);
  });

  testWidgets('the quick places', (tester) async {
    phone.lock = const LockStatus(on: true);
    await start(tester);
    for (final (name, middle) in [
      ('فوق', 0.36),
      ('الوسط', 0.56),
      ('تحت', 0.78),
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
    await press(tester, 'حطّها على شاشة القفل');
    expect(phone.applied.single.background, LockBackground.green);

    phone.pick = PhotoPick.picked;
    await press(tester, 'صورتك');
    await press(tester, 'حطّها على شاشة القفل');
    expect(phone.applied.last.background, LockBackground.photo);
  });

  testWidgets('the lock screen\'s own picture is one press away', (
    tester,
  ) async {
    await start(tester);
    await turnOn(tester);
    await press(tester, 'صورتك');
    expect(phone.askedToRead, 0);
    await press(tester, 'حطّها على شاشة القفل');
    // It is kept, so there is nothing to warn about.
    expect(find.text('الإلغاء'), findsNothing);
    expect(phone.applied.single.background, LockBackground.photo);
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
    expect(find.textContaining('من غير الإذن'), findsOneWidget);

    phone.willAllow = true;
    await press(tester, 'صورة القفل الحالية');
    await tester.tap(find.text('موافق'));
    await tester.pumpAndSettle();
    await press(tester, 'حطّها على شاشة القفل');
    expect(phone.applied.single.background, LockBackground.photo);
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
    await press(tester, 'اختار من الاستوديو');
    await press(tester, 'حطّها على شاشة القفل');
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
    await press(tester, 'حطّها على شاشة القفل');
    expect(find.text('الإلغاء'), findsOneWidget);
    expect(find.textContaining('اختارها من الاستوديو'), findsOneWidget);
  });

  testWidgets('says what keeps the notification off some lock screens', (
    tester,
  ) async {
    await start(tester);
    await turnOn(tester);
    await press(tester, 'إشعار صامت');
    expect(find.textContaining('على HONOR'), findsOneWidget);
    // Two settings on Samsung, and what the second does to other apps.
    expect(
      find.textContaining(RegExp('Cards.*Show content.*كل التطبيقات')),
      findsOneWidget,
    );
  });

  testWidgets('a photo that cannot be read says so', (tester) async {
    phone.lock = const LockStatus(on: true);
    phone.pick = PhotoPick.failed;
    await start(tester);
    await press(tester, 'صورتك');
    expect(find.textContaining('مقدرناش نفتح الصورة'), findsOneWidget);
  });

  testWidgets('changed outside: it is off, and says why', (tester) async {
    phone.lock = const LockStatus(changedOutside: true);
    await start(tester);
    expect(tester.widget<Switch>(find.byType(Switch)).value, false);
    expect(find.textContaining('خلفية القفل اتغيّرت'), findsOneWidget);
  });

  testWidgets('a phone that does not tell has a fixed ayah only', (
    tester,
  ) async {
    phone.lock = const LockStatus(on: true, fixedOnly: true);
    await start(tester);
    await press(tester, 'كل يوم');
    expect(phone.changes, isEmpty);
    expect(find.textContaining('الموبايل ده'), findsOneWidget);
  });

  testWidgets('another ayah is shown before it is applied', (tester) async {
    phone.lock = const LockStatus(on: true);
    await start(tester);
    await press(tester, 'آية تانية');
    expect(phone.applied, isEmpty);
    await press(tester, 'حطّها على شاشة القفل');
    expect(phone.appliedAyahs.single, const AyahRef(2, 152));
  });

  testWidgets('off puts the photo back, and says so', (tester) async {
    phone.lock = const LockStatus(
      on: true,
      hasPhoto: true,
      settings: LockSettings(background: LockBackground.photo),
    );
    await start(tester);
    await turnOn(tester);
    expect(phone.stopped, 1);
    expect(find.textContaining('رجّعنا صورتك'), findsOneWidget);
    expect(find.byType(LockPreview), findsNothing);
  });

  testWidgets('the photo is removed when it is not on the lock screen', (
    tester,
  ) async {
    phone.lock = const LockStatus(
      on: true,
      hasPhoto: true,
      settings: LockSettings(background: LockBackground.photo),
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
    await press(tester, 'حطّها على شاشة القفل');
    expect(find.textContaining('مش بيسمح'), findsOneWidget);
    expect(phone.lock.on, false);
  });

  testWidgets('the permission is asked for by the button, and only for the '
      'notification', (tester) async {
    await start(tester);
    await turnOn(tester);
    await press(tester, 'إشعار صامت');
    expect(phone.asked, 0);
    expect(find.byType(LockPreview), findsNothing);
    await press(tester, 'حطّها على شاشة القفل');
    // The wallpaper stays, so there is nothing to warn of.
    expect(find.text('الإلغاء'), findsNothing);
    expect(phone.asked, 1);
    expect(phone.applied.single.method, LockMethod.notification);
    await press(tester, 'خلفية');
    await press(tester, 'حطّها على شاشة القفل');
    await tester.tap(find.text('موافق'));
    await tester.pumpAndSettle();
    expect(phone.asked, 1);
    expect(phone.applied.last.method, LockMethod.wallpaper);
  });

  testWidgets('a refused notification stays off, and says where to allow it', (
    tester,
  ) async {
    phone.allowsNotifications = false;
    await start(tester);
    await turnOn(tester);
    await press(tester, 'إشعار صامت');
    await press(tester, 'حطّها على شاشة القفل');
    expect(phone.applied, isEmpty);
    expect(phone.lock.on, false);
    expect(find.textContaining('الإشعارات مقفولة'), findsOneWidget);
    await press(tester, 'إعدادات الإشعارات');
    expect(phone.settingsOpened, 1);
  });

  testWidgets('forbidden later: it is off, and says why', (tester) async {
    phone.lock = const LockStatus(
      changedOutside: true,
      settings: LockSettings(method: LockMethod.notification),
    );
    await start(tester);
    expect(find.textContaining('الإشعارات اتقفلت'), findsOneWidget);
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
