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
    },
    'reading': {'page': page, 'juz': juz, 'ar': pageSurahAr, 'en': pageSurahEn},
  };
}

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
}
