import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_iqraa/app/theme.dart';
import 'package:quran_iqraa/home/phone_widgets.dart';
import 'package:quran_iqraa/home/widgets_cubit.dart';
import 'package:quran_iqraa/screens/home_widgets_page.dart';

import 'fakes.dart';

void main() {
  late FakePhoneWidgets widgets;

  Future<void> start(
    WidgetTester tester, {
    String language = 'ar',
    Size size = const Size(390, 844),
    ThemeMode theme = ThemeMode.light,
  }) async {
    tester.view
      ..physicalSize = size * 2
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => WidgetsCubit(widgets),
        child: MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: theme,
          locale: Locale(language),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const HomeWidgetsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> see(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(finder, 120);
    await tester.pumpAndSettle();
  }

  setUp(() => widgets = FakePhoneWidgets());

  testWidgets('a style is for its own kind, and is drawn again', (
    tester,
  ) async {
    await start(tester);
    expect(widgets.previews, contains((WidgetKind.player, WidgetStyle.green)));
    widgets.previews.clear();
    await tester.tap(find.text('فاتح').first);
    await tester.pumpAndSettle();
    expect(widgets.settings.style(WidgetKind.player), WidgetStyle.light);
    expect(widgets.settings.style(WidgetKind.ayah), WidgetStyle.green);
    expect(widgets.previews, [(WidgetKind.player, WidgetStyle.light)]);
  });

  testWidgets('adding asks for that widget', (tester) async {
    await start(tester);
    await tester.tap(find.text('إضافة إلى الشاشة الرئيسية').first);
    await tester.pumpAndSettle();
    expect(widgets.added, [WidgetKind.player]);
  });

  testWidgets('a phone that cannot add shows the steps', (tester) async {
    widgets.settings = const WidgetsSettings(canPin: false);
    await start(tester);
    expect(find.text('إضافة إلى الشاشة الرئيسية'), findsNothing);
    await see(tester, find.textContaining('اضغط مطوّلًا'));
  });

  testWidgets('the change is told at once', (tester) async {
    await start(tester);
    await see(tester, find.text('كل 6 ساعات'));
    await tester.tap(find.text('كل 6 ساعات'));
    await tester.pumpAndSettle();
    expect(widgets.settings.change, AyahChange.sixHours);
  });

  testWidgets('a preview that fails leaves the choices', (tester) async {
    widgets.previewFails = true;
    await start(tester);
    await tester.tap(find.text('شفاف').first);
    await tester.pumpAndSettle();
    expect(widgets.settings.style(WidgetKind.player), WidgetStyle.clear);
  });

  for (final language in ['ar', 'en']) {
    for (final size in const [Size(320, 568), Size(390, 844)]) {
      for (final theme in [ThemeMode.light, ThemeMode.dark]) {
        testWidgets('the page fits $language $size ${theme.name}', (
          tester,
        ) async {
          await start(tester, language: language, size: size, theme: theme);
          await see(tester, find.text(language == 'ar' ? 'ثابتة' : 'Fixed'));
          expect(tester.takeException(), null);
        });
      }
    }
  }
}
