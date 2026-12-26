import 'package:material_ui/material_ui.dart';

/// The app's colours: a deep green, and gold for what is chosen or special.
@immutable
class Palette extends ThemeExtension<Palette> {
  const Palette._({
    required this.primary,
    required this.primaryDeep,
    required this.primarySoft,
    required this.primaryLine,
    required this.gold,
    required this.goldSoft,
    required this.background,
    required this.surface,
    required this.field,
    required this.line,
    required this.text,
    required this.textSoft,
    required this.textFaint,
    required this.danger,
  });

  static const light = Palette._(
    primary: Color(0xFF0B6B50),
    primaryDeep: Color(0xFF07382B),
    primarySoft: Color(0xFFE4F2EC),
    primaryLine: Color(0xFFBFDDD1),
    gold: Color(0xFFA9812F),
    goldSoft: Color(0xFFF8EFD9),
    background: Color(0xFFF7F6F1),
    surface: Color(0xFFFFFFFF),
    field: Color(0xFFF1F1EC),
    line: Color(0xFFE6E4DC),
    text: Color(0xFF16201C),
    textSoft: Color(0xFF5A655F),
    textFaint: Color(0xFF939B96),
    danger: Color(0xFFC2362B),
  );

  static const dark = Palette._(
    primary: Color(0xFF4CC09A),
    primaryDeep: Color(0xFF07382B),
    primarySoft: Color(0xFF14342A),
    primaryLine: Color(0xFF235343),
    gold: Color(0xFFD9B871),
    goldSoft: Color(0xFF332B1A),
    background: Color(0xFF0E1412),
    surface: Color(0xFF171F1C),
    field: Color(0xFF202A26),
    line: Color(0xFF29342F),
    text: Color(0xFFF0F1EC),
    textSoft: Color(0xFFAAB4AE),
    textFaint: Color(0xFF748079),
    danger: Color(0xFFF0837A),
  );

  final Color primary;

  /// The player and the home's header: dark in both modes, with [onDeep].
  final Color primaryDeep;
  final Color primarySoft;
  final Color primaryLine;
  final Color gold;
  final Color goldSoft;
  final Color background;
  final Color surface;
  final Color field;
  final Color line;
  final Color text;
  final Color textSoft;
  final Color textFaint;
  final Color danger;

  static const onDeep = Color(0xFFFFFFFF);
  static const goldOnDeep = Color(0xFFE5C988);

  /// The player's card and bar.
  static const player = Color(0xFF0B6B50);
  static const playerLine = Color(0xFF2C8A6D);

  @override
  Palette copyWith() => this;

  @override
  Palette lerp(Palette? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

extension PaletteOf on BuildContext {
  Palette get palette => Theme.of(this).extension<Palette>()!;
}

const cardRadius = 20.0;

/// Rubik is one variable font: the weight goes to its axis as well.
TextStyle rubik(
  double size, {
  int weight = 400,
  Color? color,
  double? height,
}) => TextStyle(
  fontFamily: 'Rubik',
  fontSize: size,
  height: height ?? 1.4,
  color: color,
  fontWeight: FontWeight.values[(weight ~/ 100 - 1).clamp(0, 8)],
  fontVariations: [FontVariation('wght', weight.toDouble())],
);

TextStyle ayahText(double size, Color color) => TextStyle(
  fontFamily: 'AyahText',
  fontSize: size,
  height: 1.9,
  color: color,
);

abstract final class AppTheme {
  static final light = _theme(Palette.light, Brightness.light);
  static final dark = _theme(Palette.dark, Brightness.dark);

  static ThemeData _theme(Palette c, Brightness brightness) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: const Color(0xFF0B6B50),
          brightness: brightness,
        ).copyWith(
          primary: c.primary,
          onPrimary: brightness == Brightness.dark
              ? c.primaryDeep
              : Colors.white,
          surface: c.surface,
          onSurface: c.text,
          error: c.danger,
          outlineVariant: c.line,
        );
    return ThemeData(
      colorScheme: scheme,
      brightness: brightness,
      extensions: [c],
      fontFamily: 'Rubik',
      scaffoldBackgroundColor: c.background,
      dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: rubik(18, weight: 600, color: c.text),
        iconTheme: IconThemeData(color: c.text),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: const StadiumBorder(),
          textStyle: rubik(15, weight: 500),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: const StadiumBorder(),
          side: BorderSide(color: c.primaryLine),
          textStyle: rubik(15, weight: 500),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(textStyle: rubik(14, weight: 500)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.text,
        contentTextStyle: rubik(14, color: c.background),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: rubik(18, weight: 600, color: c.text),
        contentTextStyle: rubik(14, color: c.textSoft),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        textStyle: rubik(14, color: c.text),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: c.line),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.field,
        hintStyle: rubik(14, color: c.textFaint),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
