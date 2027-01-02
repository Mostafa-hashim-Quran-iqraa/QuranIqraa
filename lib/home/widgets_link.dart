import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_settings.dart';
import '../app/strings.dart';
import '../audio/recitation_cubit.dart';
import '../library/library.dart';
import '../mushaf/mushaf_cubit.dart';
import '../mushaf/mushaf_index.dart';
import '../mushaf/mushaf_settings_cubit.dart';
import '../mushaf/riwaya.dart';
import '../screens/adhkar_page.dart';
import '../screens/reader_page.dart';
import '../screens/search_page.dart';
import '../widgets/controls.dart';
import 'phone_widgets.dart';

/// Shows the app's state in the home screen widgets, and does what they are
/// pressed for.
///
/// A widget may start the app without its screen. Nothing is drawn then, so
/// all here goes by the cubits' streams, and never waits for a build.
class WidgetsLink extends StatefulWidget {
  const WidgetsLink({required this.widgets, required this.builder, super.key});

  /// Null where there are none.
  final PhoneWidgets? widgets;

  /// The app, with the key for its navigator.
  final Widget Function(GlobalKey<NavigatorState> navigator) builder;

  @override
  State<WidgetsLink> createState() => _WidgetsLinkState();
}

class _WidgetsLinkState extends State<WidgetsLink> {
  /// The system stops an app that was started by a widget soon after.
  static const _patience = Duration(seconds: 8);

  final _navigator = GlobalKey<NavigatorState>();
  final _changes = <StreamSubscription<Object?>>[];
  Map<String, Object>? _shown;

  late final MushafCubit _mushaf = context.read();
  late final RecitationCubit _recitation = context.read();
  late final LibraryCubit _library = context.read();
  late final AppSettingsCubit _app = context.read();
  late final MushafSettingsCubit _settings = context.read();

  Riwaya get _riwaya => _settings.state.riwaya;

  @override
  void initState() {
    super.initState();
    final widgets = widget.widgets;
    if (widgets == null) return;
    for (final cubit in <BlocBase<Object?>>[
      _mushaf,
      _recitation,
      _library,
      _app,
      _settings,
    ]) {
      _changes.add(cubit.stream.listen((_) => _show(widgets)));
    }
    _show(widgets);
    widgets.listen(onCommand: _press, onPlace: _open);
  }

  @override
  void dispose() {
    for (final change in _changes) {
      unawaited(change.cancel());
    }
    super.dispose();
  }

  void _show(PhoneWidgets widgets) {
    final index = _mushaf.state.index;
    if (index == null) return;
    final player = _recitation.state;
    final ayah = player.step?.ayah ?? _recitation.last;
    final surah = index.surah(ayah.surah);
    final page = _library.state.shelf(_riwaya.numbering).lastPage ?? 1;
    final reading = index.surahAt(page);
    final snapshot = WidgetsSnapshot(
      language: _app.state.language,
      ayah: ayah,
      surahAr: surah?.nameAr ?? '',
      surahEn: surah?.nameEn ?? '',
      text: index.ayah(ayah)?.text ?? '',
      reciterAr: player.reciter.nameAr,
      reciterEn: player.reciter.nameEn,
      playing: player.playing,
      canPlay: _riwaya.playsRecitations,
      keepsAyah: !_riwaya.countsAsHafs,
      page: page,
      juz: index.juzAt(page),
      pageSurahAr: reading.nameAr,
      pageSurahEn: reading.nameEn,
    );
    final json = snapshot.toJson();
    if (_same(_shown, json)) return;
    _shown = json;
    unawaited(widgets.show(snapshot));
  }

  static bool _same(Map<String, Object>? a, Map<String, Object> b) =>
      a != null &&
      b.entries.every(
        (e) => switch (e.value) {
          final Map<String, Object> map => mapEquals(
            a[e.key] as Map<String, Object>?,
            map,
          ),
          final value => a[e.key] == value,
        },
      );

  /// Null when the Mushaf's files do not come in time.
  Future<MushafIndex?> _index([Duration? patience]) async {
    if (_mushaf.state.index case final index?) return index;
    final coming = _mushaf.stream
        .map((state) => state.index)
        .where((index) => index != null)
        .cast<MushafIndex?>()
        .firstWhere((_) => true, orElse: () => null);
    return patience == null
        ? coming
        : coming.timeout(patience, onTimeout: () => null);
  }

  Future<void> _press(WidgetCommand command) async {
    final waited = Stopwatch()..start();
    final index = await _index(_patience);
    if (index == null || !mounted || !_riwaya.playsRecitations) return;
    final step = _recitation.state.step;
    final last = _recitation.last;
    switch (command) {
      case TogglePlaying() when _recitation.state.playing:
        _recitation.pause();
        return;
      case TogglePlaying():
        _recitation.playLast(index);
      case NextAyah() when _recitation.hasNextAyah:
        _recitation.nextAyah();
      case NextAyah() when step != null:
        // The end of one ayah that was listened to, or of a range.
        if (index.after(step.ayah) case final ayah?) {
          _recitation.playFrom(index, ayah);
        }
      case PreviousAyah() when step != null:
        _recitation.previousAyah();
      case NextAyah():
        _recitation.playFrom(index, index.after(last) ?? last);
      case PreviousAyah():
        _recitation.playFrom(index, index.before(last) ?? last);
      case ListenTo(:final ayah):
        _recitation.playOnly(index, ayah);
    }
    await _started(_patience - waited.elapsed);
  }

  /// Until it is heard, or cannot be.
  Future<void> _started(Duration patience) async {
    bool settled(RecitationState state) => !state.playing || !state.loading;
    if (settled(_recitation.state)) return;
    await _recitation.stream
        .firstWhere(settled, orElse: () => _recitation.state)
        .timeout(patience, onTimeout: () => _recitation.state);
  }

  Future<void> _open(WidgetPlace place) async {
    final index = await _index();
    // The home page comes with the index.
    await WidgetsBinding.instance.endOfFrame;
    final navigator = _navigator.currentState;
    if (index == null || navigator == null || !mounted) return;
    navigator.popUntil((route) => route.isFirst);
    final context = navigator.context;
    if (!context.mounted) return;
    switch (place) {
      case OpenSearch():
        unawaited(
          navigator.push(
            MaterialPageRoute<void>(builder: (_) => const SearchPage()),
          ),
        );
      case OpenAdhkar():
        unawaited(
          navigator.push(
            MaterialPageRoute<void>(builder: (_) => const AdhkarPage()),
          ),
        );
      case OpenPage(:final page):
        openReader(context, page);
      case OpenAyah(:final ayah):
        _openAyah(context, index, ayah);
      case OpenAndPlay(:final ayah):
        _openAyah(context, index, ayah ?? _recitation.last);
        if (!_riwaya.playsRecitations) {
          showMessage(context, S.of(context).noAudioForRiwaya);
        } else if (ayah != null) {
          _recitation.playOnly(index, ayah);
        } else {
          _recitation.playLast(index);
        }
    }
  }

  void _openAyah(BuildContext context, MushafIndex index, AyahRef ayah) =>
      openHafsAyah(context, index, _riwaya, ayah);

  @override
  Widget build(BuildContext context) => widget.builder(_navigator);
}
