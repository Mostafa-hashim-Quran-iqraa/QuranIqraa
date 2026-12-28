import 'dart:typed_data';

import '../mushaf/mushaf_index.dart';

/// A button on a home screen widget. It is pressed without the app on the
/// screen, and may be what started it.
sealed class WidgetCommand {
  const WidgetCommand();
}

/// Play when nothing plays, whatever the widget still showed.
final class TogglePlaying extends WidgetCommand {
  const TogglePlaying();
}

final class NextAyah extends WidgetCommand {
  const NextAyah();
}

final class PreviousAyah extends WidgetCommand {
  const PreviousAyah();
}

/// Only this ayah.
final class ListenTo extends WidgetCommand {
  const ListenTo(this.ayah);

  final AyahRef ayah;
}

/// Where a tap on a widget leads in the app.
sealed class WidgetPlace {
  const WidgetPlace();
}

final class OpenSearch extends WidgetPlace {
  const OpenSearch();
}

/// [ayah] is numbered as in Hafs, whatever the reader's riwaya is.
final class OpenAyah extends WidgetPlace {
  const OpenAyah(this.ayah);

  final AyahRef ayah;
}

final class OpenPage extends WidgetPlace {
  const OpenPage(this.page);

  final int page;
}

/// Where the playing could not start by itself. Without an [ayah] it goes on
/// from the last one.
final class OpenAndPlay extends WidgetPlace {
  const OpenAndPlay([this.ayah]);

  final AyahRef? ayah;
}

/// What the widgets show of the app.
class WidgetsSnapshot {
  const WidgetsSnapshot({
    required this.language,
    required this.ayah,
    required this.surahAr,
    required this.surahEn,
    required this.text,
    required this.reciterAr,
    required this.reciterEn,
    required this.playing,
    required this.canPlay,
    this.keepsAyah = false,
    required this.page,
    required this.juz,
    required this.pageSurahAr,
    required this.pageSurahEn,
  });

  final String language;

  /// The one that is recited, or was last.
  final AyahRef ayah;
  final String surahAr;
  final String surahEn;
  final String text;
  final String reciterAr;
  final String reciterEn;
  final bool playing;

  /// The reader's riwaya has recitations.
  final bool canPlay;

  /// The Mushaf that is open is numbered otherwise, so [ayah] is another one in
  /// it. The widget keeps what it shows.
  final bool keepsAyah;

  /// Where the reader stopped.
  final int page;
  final int juz;
  final String pageSurahAr;
  final String pageSurahEn;

  /// As `WidgetState.kt` reads it.
  Map<String, Object> toJson() => {
    'language': language,
    'player': {
      'ref': '$ayah',
      'ar': surahAr,
      'en': surahEn,
      'text': text,
      'reciterAr': reciterAr,
      'reciterEn': reciterEn,
      'playing': playing,
      'canPlay': canPlay,
      'keeps': keepsAyah,
    },
    'reading': {'page': page, 'juz': juz, 'ar': pageSurahAr, 'en': pageSurahEn},
  };
}

enum WidgetKind { player, ayah, reading }

enum WidgetStyle { green, light, clear }

/// When the ayah that comes by itself changes, in the widget and on the lock
/// screen.
enum AyahChange { fixed, daily, sixHours }

class WidgetsSettings {
  const WidgetsSettings({
    this.styles = const {},
    this.change = AyahChange.daily,
    this.canPin = true,
  });

  final Map<WidgetKind, WidgetStyle> styles;
  final AyahChange change;

  /// The home screen lets an app add its widgets.
  final bool canPin;

  WidgetStyle style(WidgetKind kind) => styles[kind] ?? WidgetStyle.green;

  WidgetsSettings copyWith({
    Map<WidgetKind, WidgetStyle>? styles,
    AyahChange? change,
  }) => WidgetsSettings(
    styles: styles ?? this.styles,
    change: change ?? this.change,
    canPin: canPin,
  );
}

/// The ayah on the lock screen: in its wallpaper, or a silent notification.
enum LockMethod { wallpaper, notification }

enum LockBackground { photo, green, cream, night }

enum LockTextSize { small, medium, large, largest }

/// Where the ayah stands, in parts of the screen.
class LockFrame {
  const LockFrame(this.left, this.top, this.width, this.height);

  static const minWidth = 0.5;
  static const minHeight = 0.14;
  static const edge = 0.02;

  final double left;
  final double top;
  final double width;
  final double height;

  double get middle => top + height / 2;

  LockFrame moved(double dx, double dy) =>
      LockFrame(left + dx, top + dy, width, height).inside();

  LockFrame centredAt(double middle) =>
      LockFrame((1 - width) / 2, middle - height / 2, width, height).inside();

  /// A corner was dragged; the one across from it stays.
  LockFrame resized(
    double dx,
    double dy, {
    required bool fromLeft,
    required bool fromTop,
  }) {
    final right = left + width;
    final bottom = top + height;
    final l = fromLeft ? (left + dx).clamp(edge, right - minWidth) : left;
    final t = fromTop ? (top + dy).clamp(edge, bottom - minHeight) : top;
    final r = fromLeft ? right : (right + dx).clamp(left + minWidth, 1 - edge);
    final b = fromTop ? bottom : (bottom + dy).clamp(top + minHeight, 1 - edge);
    return LockFrame(l, t, r - l, b - t);
  }

  LockFrame inside() {
    final w = width.clamp(minWidth, 1 - 2 * edge);
    final h = height.clamp(minHeight, 1 - 2 * edge);
    return LockFrame(
      left.clamp(edge, 1 - edge - w),
      top.clamp(edge, 1 - edge - h),
      w,
      h,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is LockFrame &&
      other.left == left &&
      other.top == top &&
      other.width == width &&
      other.height == height;

  @override
  int get hashCode => Object.hash(left, top, width, height);
}

class LockSettings {
  const LockSettings({
    this.method = LockMethod.wallpaper,
    this.background = LockBackground.green,
    this.frame = const LockFrame(0.1, 0.46, 0.8, 0.2),
    this.size = LockTextSize.medium,
  });

  final LockMethod method;
  final LockBackground background;
  final LockFrame frame;
  final LockTextSize size;

  LockSettings copyWith({
    LockMethod? method,
    LockBackground? background,
    LockFrame? frame,
    LockTextSize? size,
  }) => LockSettings(
    method: method ?? this.method,
    background: background ?? this.background,
    frame: frame ?? this.frame,
    size: size ?? this.size,
  );

  @override
  bool operator ==(Object other) =>
      other is LockSettings &&
      other.method == method &&
      other.background == background &&
      other.frame == frame &&
      other.size == size;

  @override
  int get hashCode => Object.hash(method, background, frame, size);
}

/// What the phone has now.
class LockStatus {
  const LockStatus({
    this.on = false,
    this.settings = const LockSettings(),
    this.ayah = const AyahRef(94, 6),
    this.hasPhoto = false,
    this.fixedOnly = false,
    this.changedOutside = false,
    this.aspect = 2.2,
    this.canTakeCurrent = true,
  });

  final bool on;
  final LockSettings settings;
  final AyahRef ayah;

  /// The reader picked one before.
  final bool hasPhoto;

  /// The phone does not tell whose wallpaper is there, so it is not changed
  /// by itself.
  final bool fixedOnly;

  /// It went off because the reader chose another wallpaper, or forbade the
  /// notifications.
  final bool changedOutside;

  /// The screen's height for its width.
  final double aspect;

  /// Whether this app asks for what reading the lock screen's picture takes.
  final bool canTakeCurrent;
}

/// [notAllowed] and [ours], which has an ayah on it already, are for the picture
/// on the lock screen only.
enum PhotoPick { picked, cancelled, failed, notAllowed, ours }

/// [notOurs]: the wallpaper there is not ours, and the reader has to agree that
/// it goes.
enum LockResult { done, notAllowed, notOurs, failed }

enum LockStop { photoBack, removed, notOurs, hidden }

/// The widgets of the phone's home screen, and the ayah on its lock screen.
/// There are none on iOS.
abstract interface class PhoneWidgets {
  /// From now on [onCommand] and [onPlace] get what the widgets were pressed
  /// for, first what waited while the app started. The system lets the app
  /// work without a screen until [onCommand]'s future ends.
  void listen({
    required Future<void> Function(WidgetCommand command) onCommand,
    required void Function(WidgetPlace place) onPlace,
  });

  Future<void> show(WidgetsSnapshot snapshot);

  Future<WidgetsSettings> read();

  Future<void> setStyle(WidgetKind kind, WidgetStyle style);

  Future<void> setChange(AyahChange change);

  /// The phone asks the reader first.
  Future<void> add(WidgetKind kind);

  /// A PNG of the widget as the home screen would show it.
  Future<Uint8List> preview(WidgetKind kind, WidgetStyle style);

  /// When the page is [opening], a photo that was picked and not applied is
  /// forgotten.
  Future<LockStatus> lockStatus({bool opening = false});

  /// The phone's own picker. It is kept only when it is applied.
  Future<PhotoPick> pickPhoto();

  /// The picture that is on the lock screen now, kept as a picked one is. It
  /// asks the reader to allow it only with [ask].
  Future<PhotoPick> currentPhoto({bool ask = false});

  Future<void> removePhoto();

  Future<Uint8List> lockBackground(LockBackground background);

  /// The ayah and its place at the size of the frame, clear behind.
  Future<Uint8List> lockText(LockSettings settings, AyahRef ayah);

  Future<AyahRef> anotherAyah(AyahRef after);

  Future<LockResult> applyLock(
    LockSettings settings,
    AyahRef ayah, {
    bool agreed = false,
  });

  Future<LockStop> stopLock();

  /// The phone asks the reader, when it must. True when they are allowed.
  Future<bool> askNotifications();

  Future<void> openNotificationSettings();
}
