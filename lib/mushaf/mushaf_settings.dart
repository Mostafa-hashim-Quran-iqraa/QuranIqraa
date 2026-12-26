import 'dart:ui';

import 'riwaya.dart';

/// Everything on the page that has a colour.
enum MushafPart {
  background,
  text,
  suraHeader,
  suraName,
  ayahNumber,
  pageHeader,
  selection,
  bookmark,
  pageBorder;

  /// Drawn over the text, so it lets the page show through.
  bool get isHighlight => this == selection || this == bookmark;
}

class MushafColors {
  const MushafColors(this._colors);

  final Map<MushafPart, Color> _colors;

  Color operator [](MushafPart part) => _colors[part]!;

  MushafColors change(MushafPart part, Color color) =>
      MushafColors({..._colors, part: color});

  Map<String, Object?> toJson() => {
    for (final e in _colors.entries) e.key.name: e.value.toARGB32(),
  };

  /// What is missing or broken in [json] comes from [base].
  static MushafColors read(Object? json, MushafColors base) => MushafColors({
    for (final part in MushafPart.values)
      part: switch (json) {
        Map() when json[part.name] is int => Color(json[part.name]! as int),
        _ => base[part],
      },
  });

  @override
  bool operator ==(Object other) =>
      other is MushafColors &&
      MushafPart.values.every((p) => other[p] == this[p]);

  @override
  int get hashCode => Object.hashAll(MushafPart.values.map((p) => this[p]));
}

/// A ready-made set of colours.
class MushafPreset {
  const MushafPreset(this.nameAr, this.nameEn, this.colors);

  final String nameAr;
  final String nameEn;
  final MushafColors colors;
}

MushafColors _colors(
  int background,
  int text,
  int accent,
  int number, {
  required int selection,
  required int bookmark,
}) => MushafColors({
  MushafPart.background: Color(background),
  MushafPart.text: Color(text),
  MushafPart.suraHeader: Color(accent),
  MushafPart.suraName: Color(accent),
  MushafPart.ayahNumber: Color(number),
  MushafPart.pageHeader: Color(accent),
  MushafPart.selection: Color(selection),
  MushafPart.bookmark: Color(bookmark),
  MushafPart.pageBorder: Color(accent),
});

final lightPresets = [
  MushafPreset(
    'ورق المصحف',
    'Mushaf paper',
    _colors(
      0xFFFDF8EE,
      0xFF1C1A16,
      0xFF0B5D46,
      0xFFA9812F,
      selection: 0x5534A583,
      bookmark: 0x55E0B24A,
    ),
  ),
  MushafPreset(
    'أبيض ناصع',
    'Pure white',
    _colors(
      0xFFFFFFFF,
      0xFF000000,
      0xFF14352A,
      0xFFB30101,
      selection: 0x5534A583,
      bookmark: 0x55E0B24A,
    ),
  ),
  MushafPreset(
    'أزرق هادي',
    'Calm blue',
    _colors(
      0xFFF4F8FC,
      0xFF10202E,
      0xFF0073C9,
      0xFF0073C9,
      selection: 0x550073C9,
      bookmark: 0x55E0B24A,
    ),
  ),
  MushafPreset(
    'رملي',
    'Sand',
    _colors(
      0xFFF1E4CC,
      0xFF2E2214,
      0xFF7A5630,
      0xFF7A5630,
      selection: 0x55AF8F6E,
      bookmark: 0x5534A583,
    ),
  ),
];

final darkPresets = [
  MushafPreset(
    'ليلي',
    'Night',
    _colors(
      0xFF10161A,
      0xFFECE7DA,
      0xFFD9B871,
      0xFFD9B871,
      selection: 0x5534A583,
      bookmark: 0x55D9B871,
    ),
  ),
  MushafPreset(
    'أسود كامل',
    'True black',
    _colors(
      0xFF000000,
      0xFFDADADA,
      0xFF5FC7A3,
      0xFF5FC7A3,
      selection: 0x5534A583,
      bookmark: 0x55D9B871,
    ),
  ),
  MushafPreset(
    'أخضر غامق',
    'Deep green',
    _colors(
      0xFF14352A,
      0xFFF3EBD8,
      0xFFE0C382,
      0xFFE0C382,
      selection: 0x5560C9A0,
      bookmark: 0x55E0C382,
    ),
  ),
  MushafPreset(
    'بني دافي',
    'Warm brown',
    _colors(
      0xFF231B14,
      0xFFEFDFC5,
      0xFFCFA36B,
      0xFFCFA36B,
      selection: 0x55AF8F6E,
      bookmark: 0x5560C9A0,
    ),
  ),
];

/// 0 is the printed page's own size; each step is a quarter larger.
const largestFontStep = 6;

/// How the Mushaf looks. The reader's night does not follow the app's.
class MushafSettings {
  const MushafSettings({
    required this.light,
    required this.dark,
    this.riwaya = Riwaya.hafs,
    this.night = false,
    this.fontStep = 0,
    this.bold = false,
    this.showHeader = true,
    this.quarterMessage = true,
    this.showBookmarks = true,
    this.suraFrame = SuraFrame.classic,
    this.pageBorder = PageBorder.none,
  });

  static final standard = MushafSettings(
    light: lightPresets.first.colors,
    dark: darkPresets.first.colors,
  );

  final Riwaya riwaya;
  final bool night;
  final MushafColors light;
  final MushafColors dark;
  final int fontStep;
  final bool bold;
  final bool showHeader;
  final bool quarterMessage;
  final bool showBookmarks;
  final SuraFrame suraFrame;
  final PageBorder pageBorder;

  MushafColors get colors => night ? dark : light;
  double get fontScale => 1 + fontStep * 0.25;

  MushafSettings withColors(MushafColors colors) =>
      night ? copyWith(dark: colors) : copyWith(light: colors);

  MushafSettings copyWith({
    Riwaya? riwaya,
    bool? night,
    MushafColors? light,
    MushafColors? dark,
    int? fontStep,
    bool? bold,
    bool? showHeader,
    bool? quarterMessage,
    bool? showBookmarks,
    SuraFrame? suraFrame,
    PageBorder? pageBorder,
  }) => MushafSettings(
    riwaya: riwaya ?? this.riwaya,
    night: night ?? this.night,
    light: light ?? this.light,
    dark: dark ?? this.dark,
    fontStep: (fontStep ?? this.fontStep).clamp(0, largestFontStep),
    bold: bold ?? this.bold,
    showHeader: showHeader ?? this.showHeader,
    quarterMessage: quarterMessage ?? this.quarterMessage,
    showBookmarks: showBookmarks ?? this.showBookmarks,
    suraFrame: suraFrame ?? this.suraFrame,
    pageBorder: pageBorder ?? this.pageBorder,
  );

  Map<String, Object?> toJson() => {
    'riwaya': riwaya.name,
    'night': night,
    'light': light.toJson(),
    'dark': dark.toJson(),
    'fontStep': fontStep,
    'bold': bold,
    'showHeader': showHeader,
    'quarterMessage': quarterMessage,
    'showBookmarks': showBookmarks,
    'suraFrame': suraFrame.name,
    'pageBorder': pageBorder.name,
  };

  /// Whatever cannot be read, such as a value of a later version, is as in
  /// [standard].
  factory MushafSettings.read(Object? json) {
    final base = standard;
    if (json is! Map) return base;
    bool? flag(String key) => json[key] is bool ? json[key] as bool : null;
    T? named<T extends Enum>(List<T> values, String key) =>
        values.where((v) => v.name == json[key]).firstOrNull;
    return base.copyWith(
      riwaya: named(Riwaya.values, 'riwaya'),
      night: flag('night'),
      light: MushafColors.read(json['light'], base.light),
      dark: MushafColors.read(json['dark'], base.dark),
      fontStep: json['fontStep'] is int ? json['fontStep'] as int : null,
      bold: flag('bold'),
      showHeader: flag('showHeader'),
      quarterMessage: flag('quarterMessage'),
      showBookmarks: flag('showBookmarks'),
      suraFrame: named(SuraFrame.values, 'suraFrame'),
      pageBorder: named(PageBorder.values, 'pageBorder'),
    );
  }

  Object get _key => (
    riwaya, night, light, dark, fontStep, bold, showHeader, //
    quarterMessage, showBookmarks, suraFrame, pageBorder,
  );

  @override
  bool operator ==(Object other) =>
      other is MushafSettings && other._key == _key;

  @override
  int get hashCode => _key.hashCode;
}
