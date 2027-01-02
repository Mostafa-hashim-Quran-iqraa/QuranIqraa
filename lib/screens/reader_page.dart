import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_settings.dart';
import '../app/strings.dart';
import '../app/theme.dart';
import '../audio/recitation_audio.dart';
import '../audio/recitation_cubit.dart';
import '../library/library.dart';
import '../mushaf/mushaf_cubit.dart';
import '../mushaf/mushaf_index.dart';
import '../mushaf/mushaf_settings.dart';
import '../mushaf/mushaf_settings_cubit.dart';
import '../mushaf/riwaya.dart';
import '../sdk/mushaf_sdk.dart';
import '../voice/review_cubit.dart';
import '../voice/voice_ear.dart';
import '../voice/voice_model_cubit.dart';
import '../widgets/keep_awake.dart';
import '../widgets/app_sheet.dart';
import '../widgets/controls.dart';
import '../widgets/status_views.dart';
import 'ayah_menu.dart';
import 'display_sheet.dart';
import 'jump_sheet.dart';
import 'mistake_sheets.dart';
import 'mushaf_settings_page.dart';
import 'recitation_bar.dart';
import 'recitation_panel.dart';
import 'review_bar.dart';
import 'search_page.dart';
import 'voice_search_page.dart';

/// Opens the Mushaf at [page]. [ayah] is marked until the reader touches the
/// page. With [review] the voice review starts, from that ayah.
void openReader(
  BuildContext context,
  int page, {
  AyahRef? ayah,
  bool review = false,
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => ReaderPage(page: page, ayah: ayah, review: review),
  ),
);

/// Opens the Mushaf at [ayah], which is numbered as in Hafs. Where [riwaya] is
/// numbered otherwise, at its surah.
void openHafsAyah(
  BuildContext context,
  MushafIndex index,
  Riwaya riwaya,
  AyahRef ayah,
) {
  final page = riwaya.countsAsHafs ? index.pageOf(ayah) : null;
  if (page != null) {
    openReader(context, page, ayah: ayah);
  } else {
    openReader(context, index.surah(ayah.surah)?.page ?? 1);
  }
}

/// The Mushaf. The bars lie over the page, so showing them moves nothing.
class ReaderPage extends StatefulWidget {
  const ReaderPage({
    required this.page,
    this.ayah,
    this.review = false,
    super.key,
  });

  final int page;
  final AyahRef? ayah;
  final bool review;

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> with WidgetsBindingObserver {
  late final MushafTurner _turner = context.read<MushafSdk>().turner();
  late final LibraryCubit _library = context.read();
  late final MushafSettingsCubit _settings = context.read();

  late final ReviewCubit _review;

  late int _page = widget.page;
  late AyahRef? _marked = widget.ayah;
  bool _bars = true;
  bool _panel = false;

  /// The ayah pressed for long, its word, and its place on the screen.
  (AyahRef, WordRef?, Rect)? _pressed;

  /// Where a turn that the reader did not make by hand is going.
  int? _turningTo;
  Timer? _saving;

  /// The largest status bar seen: it goes away with the bars, and the page
  /// must not move.
  double _top = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Not by the focus: a field or a sheet takes it, and may not give it back.
    HardwareKeyboard.instance.addHandler(_onKey);
    _review = ReviewCubit(
      ear: context.read(),
      library: _library,
      sdk: context.read(),
      store: context.read(),
    );
    final keepAwake = context.read<AppSettingsCubit>().state.keepAwake;
    ScreenAwake.keep(this, on: keepAwake);
    _save();
    if (widget.review) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final index = context.read<MushafCubit>().state.index;
        if (index != null) unawaited(_startReview(index, widget.ayah));
      });
    }
  }

  @override
  void dispose() {
    if (_saving?.isActive ?? false) {
      _saving!.cancel();
      _save();
    }
    WidgetsBinding.instance.removeObserver(this);
    HardwareKeyboard.instance.removeHandler(_onKey);
    unawaited(_review.close());
    _turner.dispose();
    _wide.dispose();
    ScreenAwake.keep(this, on: false);
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    super.dispose();
  }

  /// The microphone closes with the screen.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) _review.stop();
  }

  String get _numbering => _settings.state.riwaya.numbering;

  /// How far down a page wider than the screen is tall has been read.
  final _wide = ScrollController();

  void _save() => _library.read(_numbering, _page);

  void _showBars(bool on) {
    if (on == _bars) return;
    setState(() => _bars = on);
    unawaited(
      SystemChrome.setEnabledSystemUIMode(
        on ? SystemUiMode.edgeToEdge : SystemUiMode.immersiveSticky,
      ),
    );
  }

  void _onPage(int page) {
    if (page == _page) return;
    final byHand = _turningTo == null;
    if (page == _turningTo) _turningTo = null;
    setState(() {
      _page = page;
      _pressed = null;
    });
    if (_wide.hasClients) _wide.jumpTo(0);
    if (byHand) {
      _showBars(false);
      _review.moveTo(page);
    }
    _saving?.cancel();
    _saving = Timer(const Duration(milliseconds: 700), _save);
  }

  void _goTo(int page) {
    if (page == _page) return;
    _turningTo = page;
    _turner.goTo(page);
  }

  void _onTap() {
    if (_pressed != null || _marked != null) {
      final menu = _pressed != null;
      setState(() {
        _pressed = null;
        _marked = null;
      });
      if (menu) return;
    }
    _showBars(!_bars);
  }

  void _closeMenu() {
    if (_pressed != null) setState(() => _pressed = null);
  }

  /// The volume keys turn the page, as by hand. While it recites they are the
  /// volume, and under another page or sheet too.
  bool _onKey(KeyEvent event) {
    final by = switch (event.logicalKey) {
      LogicalKeyboardKey.audioVolumeDown => 1,
      LogicalKeyboardKey.audioVolumeUp => -1,
      _ => 0,
    };
    if (by == 0 ||
        !context.read<AppSettingsCubit>().state.volumeKeys ||
        context.read<RecitationCubit>().state.playing ||
        !(ModalRoute.of(context)?.isCurrent ?? false)) {
      return false;
    }
    if (event is KeyDownEvent) {
      final next = _page + by;
      if (next >= 1 && next <= mushafPages) {
        _turningTo = null;
        _turner.goTo(next);
      }
    }
    return true;
  }

  /// Turns with the recitation, unless the reader has turned away from it.
  void _follow(AyahRef? before, AyahRef? now, MushafIndex index) {
    if (now == null) return;
    final page = index.pageOf(now);
    if (page == null) return;
    if (before == null || index.pageOf(before) == (_turningTo ?? _page)) {
      _goTo(page);
    }
  }

  void _play(MushafIndex index, [AyahRef? from]) {
    _review.stop();
    final cubit = context.read<RecitationCubit>();
    if (!_settings.state.riwaya.playsRecitations) {
      showMessage(context, S.of(context).noAudioForRiwaya);
      return;
    }
    from == null ? cubit.play(index, _page) : cubit.playFrom(index, from);
  }

  Future<void> _startReview(MushafIndex index, [AyahRef? from]) async {
    final riwaya = _settings.state.riwaya;
    if (!riwaya.understandsVoice) {
      showMessage(context, S.of(context).reviewSoon);
      return;
    }
    // Or the microphone hears the reciter that is playing.
    context.read<RecitationCubit>().pause();
    final model = context.read<VoiceModelCubit>().state;
    final files = switch (model.status) {
      VoiceModelReady(:final files) when model.noticeSeen => files,
      _ => await _push<VoiceModelFiles>(const VoiceSetupPage()),
    };
    if (files == null || !mounted) return;
    setState(() {
      _marked = null;
      _pressed = null;
      _panel = false;
    });
    _showBars(false);
    ScreenAwake.keep(this, on: true);
    await _review.start(
      files,
      riwaya: riwaya,
      index: index,
      page: _page,
      from: from,
    );
  }

  void _onReview(ReviewState before, ReviewState now) {
    if (before.isOn && now.isOn && before.page != now.page) _goTo(now.page);
    if (!before.isOn || now.isOn) return;
    _showBars(true);
    ScreenAwake.keep(
      this,
      on: context.read<AppSettingsCubit>().state.keepAwake,
    );
    final s = S.of(context);
    switch (now.problem) {
      case VoiceProblem.notAllowed:
        showMessage(context, '${s.voiceNotAllowed}. ${s.voiceNotAllowedHint}');
      case VoiceProblem.microphone:
        showMessage(context, '${s.voiceBusy}. ${s.voiceBusyHint}');
      case VoiceProblem.model:
        // Asked for again the next time.
        unawaited(context.read<VoiceModelCubit>().discard());
        showMessage(context, s.voiceDownloadFailed);
      case null when before.stage == ReviewStage.finishing:
        showMessage(context, s.reviewDone(now.mistakes));
      case null:
        break;
    }
  }

  Future<T?> _push<T>(Widget page) async {
    final result = await Navigator.of(context)
        .push(MaterialPageRoute<T>(builder: (_) => page));
    // Another page may have brought the system's bars back.
    if (mounted && !_bars) {
      unawaited(
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky),
      );
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final settings = context.watch<MushafSettingsCubit>().state;
    final index = context.select<MushafCubit, MushafIndex?>(
      (cubit) => cubit.state.index,
    );
    final colors = settings.colors;
    final background = colors[MushafPart.background];
    _top = math.max(_top, MediaQuery.viewPaddingOf(context).top);
    if (index == null) {
      return MushafLoading(
        background: background,
        color: colors[MushafPart.suraHeader],
      );
    }
    final shelf = context.select<LibraryCubit, Shelf>(
      (cubit) => cubit.state.shelf(settings.riwaya.numbering),
    );
    final step = context.select((RecitationCubit cubit) => cubit.state.step);
    final reciting = settings.riwaya.playsRecitations;
    final icons = settings.night ? Brightness.light : Brightness.dark;
    return BlocProvider.value(
      value: _review,
      child: _ReviewListener(
        onChanged: _onReview,
        builder: (context, review) => MultiBlocListener(
          listeners: [
            // The ayah of a mistake may be heard during the review.
            BlocListener<RecitationCubit, RecitationState>(
              listenWhen: (a, b) => !a.playing && b.playing,
              listener: (_, _) => _review.stop(),
            ),
            BlocListener<RecitationCubit, RecitationState>(
              listenWhen: (a, b) => a.notice != b.notice && b.notice != null,
              listener: (context, state) {
                final notice = state.notice!;
                final surah = index.surah(notice.ayah.surah);
                showMessage(
                  context,
                  notice.problem == RecitationProblem.offline
                      ? s.offline
                      : s.unavailable(
                          s.place(
                            s.name(surah?.nameAr ?? '', surah?.nameEn ?? ''),
                            notice.ayah.ayah,
                          ),
                        ),
                );
              },
            ),
          ],
          child: PopScope(
            canPop: _pressed == null,
            onPopInvokedWithResult: (popped, _) {
              if (!popped) _closeMenu();
            },
            child: _StepListener(
              onChanged: (before, now) => _follow(before, now, index),
              child: AnnotatedRegion(
                value: SystemUiOverlayStyle(
                  statusBarColor: Colors.transparent,
                  statusBarIconBrightness: icons,
                  statusBarBrightness: settings.night
                      ? Brightness.dark
                      : Brightness.light,
                  systemNavigationBarColor: Colors.transparent,
                  systemNavigationBarIconBrightness: icons,
                ),
                child: MushafTheme(
                  child: Scaffold(
                    backgroundColor: background,
                    resizeToAvoidBottomInset: false,
                    body: Focus(
                      autofocus: true,
                      child: Stack(
                        children: [
                          Positioned.fill(
                            top: _top,
                            // The bar of the review stays, so it covers no line.
                            bottom: review.isOn
                                ? RecitationBar.height + _reviewMargin
                                : 0,
                            child: MediaQuery.removePadding(
                              context: context,
                              removeTop: true,
                              removeBottom: true,
                              child: _WidePages(
                                controller: _wide,
                                enlarged: settings.fontScale > 1,
                                builder: (placed) =>
                                    context.read<MushafSdk>().pages(
                                      key: ValueKey(settings.riwaya),
                                      settings: settings,
                                      page: _page,
                                      turner: _turner,
                                      hidden: review.hidden,
                                      reading: review.reading,
                                      highlighted:
                                          reciting &&
                                              step != null &&
                                              !step.basmala
                                          ? step.ayah
                                          : _marked,
                                      bookmarks: shelf.ayahs,
                                      mistakes: shelf.openMistakes,
                                      onMistake: (word) => showMistakes(
                                        context,
                                        index: index,
                                        numbering: _numbering,
                                        word: word,
                                        overMushaf: true,
                                        onRecite: () =>
                                            _startReview(index, word.ayah),
                                      ),
                                      onPage: _onPage,
                                      onTap: _onTap,
                                      onAyahPressed: (ayah, word, place) =>
                                          setState(
                                            () => _pressed = (
                                              ayah,
                                              word,
                                              placed(place),
                                            ),
                                          ),
                                    ),
                              ),
                            ),
                          ),
                          _Bar(
                            shown: _bars,
                            onTouch: _closeMenu,
                            top: true,
                            child: _TopBar(
                              index: index,
                              page: _page,
                              saved: shelf.ofPage(_page) != null,
                              onSave: () =>
                                  _library.toggle(_numbering, page: _page),
                              onJump: () async {
                                final page = await showJumpSheet(
                                  context,
                                  page: _page,
                                  overMushaf: true,
                                );
                                if (page != null) _goTo(page);
                              },
                              onSearch: () => _push(
                                SearchPage(
                                  onPicked: (hit) {
                                    setState(() => _marked = hit.ayah?.ref);
                                    _goTo(hit.page);
                                  },
                                ),
                              ),
                              onDisplay: () => showDisplaySheet(
                                context,
                                onMore: () =>
                                    _push(MushafSettingsPage(page: _page)),
                              ),
                            ),
                          ),
                          _Bar(
                            shown: _bars || review.isOn,
                            onTouch: _closeMenu,
                            top: false,
                            child: review.isOn
                                ? const ReviewBar()
                                : AnimatedSize(
                                    duration: const Duration(milliseconds: 200),
                                    alignment: Alignment.bottomCenter,
                                    child: _panel
                                        ? RecitationPanel(
                                            index: index,
                                            page: _page,
                                            onPlay: () => _play(index),
                                            onClose: () =>
                                                setState(() => _panel = false),
                                          )
                                        : RecitationBar(
                                            page: _page,
                                            onPage: _goTo,
                                            onPlay: () => _play(index),
                                            onPanel: () =>
                                                setState(() => _panel = true),
                                            onReview: () => _startReview(index),
                                          ),
                                  ),
                          ),
                          if (_pressed case (
                            final ayah,
                            final word,
                            final place,
                          ))
                            AyahMenu(
                              index: index,
                              numbering: settings.riwaya.numbering,
                              ayah: ayah,
                              word: word,
                              place: place,
                              onPlay: reciting
                                  ? () => _play(index, ayah)
                                  : null,
                              onClose: _closeMenu,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static const _reviewMargin = 24.0;
}

/// Builds with the review, and tells of what it was before too.
class _ReviewListener extends StatefulWidget {
  const _ReviewListener({required this.onChanged, required this.builder});

  final void Function(ReviewState before, ReviewState now) onChanged;
  final Widget Function(BuildContext context, ReviewState review) builder;

  @override
  State<_ReviewListener> createState() => _ReviewListenerState();
}

class _ReviewListenerState extends State<_ReviewListener> {
  late ReviewState _review = context.read<ReviewCubit>().state;

  @override
  Widget build(BuildContext context) => BlocConsumer<ReviewCubit, ReviewState>(
    listener: (_, now) {
      final before = _review;
      _review = now;
      widget.onChanged(before, now);
    },
    builder: widget.builder,
  );
}

/// Tells of the ayah that was playing and the one that is.
class _StepListener extends StatefulWidget {
  const _StepListener({required this.onChanged, required this.child});

  final void Function(AyahRef? before, AyahRef? now) onChanged;
  final Widget child;

  @override
  State<_StepListener> createState() => _StepListenerState();
}

class _StepListenerState extends State<_StepListener> {
  late AyahRef? _ayah = context.read<RecitationCubit>().state.step?.ayah;

  @override
  Widget build(BuildContext context) =>
      BlocListener<RecitationCubit, RecitationState>(
        listenWhen: (_, state) => state.step?.ayah != _ayah,
        listener: (_, state) {
          final before = _ayah;
          _ayah = state.step?.ayah;
          widget.onChanged(before, _ayah);
        },
        child: widget.child,
      );
}

/// Slides away over its own edge.
class _Bar extends StatelessWidget {
  const _Bar({
    required this.shown,
    required this.top,
    required this.onTouch,
    required this.child,
  });

  final VoidCallback onTouch;

  final bool shown;
  final bool top;
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: top ? Alignment.topCenter : Alignment.bottomCenter,
    child: IgnorePointer(
      ignoring: !shown,
      child: ExcludeSemantics(
        excluding: !shown,
        child: AnimatedSlide(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          offset: shown ? Offset.zero : Offset(0, top ? -1 : 1),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 220),
            opacity: shown ? 1 : 0,
            child: Listener(
              onPointerDown: (_) => onTouch(),
              child: top
                  ? child
                  : SafeArea(
                      top: false,
                      minimum: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                      child: Center(
                        heightFactor: 1,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 560),
                          child: child,
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.index,
    required this.page,
    required this.saved,
    required this.onSave,
    required this.onJump,
    required this.onSearch,
    required this.onDisplay,
  });

  final MushafIndex index;
  final int page;
  final bool saved;
  final VoidCallback onSave;
  final VoidCallback onJump;
  final VoidCallback onSearch;
  final VoidCallback onDisplay;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final surah = index.surahAt(page);
    Widget button(
      String label,
      IconData icon,
      VoidCallback onTap, [
      Color? color,
    ]) => IconButton(
      tooltip: label,
      onPressed: onTap,
      icon: Icon(icon, color: color ?? c.text),
    );
    return Material(
      color: c.surface,
      elevation: 3,
      shadowColor: const Color(0x33000000),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 58,
          child: Row(
            children: [
              const BackButton(),
              Expanded(
                child: Tooltip(
                  message: s.jump,
                  child: InkWell(
                    onTap: onJump,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                s.surahName(s.name(surah.nameAr, surah.nameEn)),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: rubik(16, weight: 600, color: c.text),
                              ),
                            ),
                            Icon(
                              Icons.expand_more_rounded,
                              size: 18,
                              color: c.textSoft,
                            ),
                          ],
                        ),
                        Text(
                          '${s.page(page)} · ${s.juz(index.juzAt(page))}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: rubik(12.5, color: c.textSoft),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              button(s.search, Icons.search_rounded, onSearch),
              button(
                saved ? s.unsavePage : s.savePage,
                saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                onSave,
                saved ? c.gold : null,
              ),
              button(s.display, Icons.text_fields_rounded, onDisplay),
            ],
          ),
        ),
      ),
    );
  }
}

/// On its side the phone is too low for a whole page: the page is laid out as
/// on an upright phone, enlarged to the width of the screen, and moves down
/// under it. A page with enlarged text already moves by itself.
class _WidePages extends StatefulWidget {
  const _WidePages({
    required this.controller,
    required this.enlarged,
    required this.builder,
  });

  final ScrollController controller;
  final bool enlarged;

  /// Builds the pages. It is given what turns the place of a word, as the pages
  /// tell it, into its place on the screen: they do not know they are enlarged.
  final Widget Function(Rect Function(Rect place) placed) builder;

  @override
  State<_WidePages> createState() => _WidePagesState();
}

class _WidePagesState extends State<_WidePages> {
  static const _upright = Size(400, 660);

  var _touch = Offset.zero;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final screen = box.biggest;
      final wide = screen.width > screen.height;
      final moves = wide && !widget.enlarged;
      final width = wide ? _upright.width : screen.width;
      final scale = screen.width / width;
      final height = moves ? _upright.height : screen.height / scale;
      final media = MediaQuery.of(context);
      // The same widgets either way, so turning the phone keeps the page.
      return SingleChildScrollView(
        controller: widget.controller,
        physics: moves ? null : const NeverScrollableScrollPhysics(),
        child: SizedBox(
          width: screen.width,
          height: height * scale,
          child: FittedBox(
            child: SizedBox(
              width: width,
              height: height,
              child: Listener(
                onPointerDown: (event) => _touch = event.position,
                child: MediaQuery(
                  // The pages are drawn as sharp as they are shown.
                  data: media.copyWith(
                    devicePixelRatio: media.devicePixelRatio * scale,
                  ),
                  child: widget.builder(
                    // Its distance from the finger is what was enlarged.
                    (place) =>
                        _touch + (place.topLeft - _touch) * scale &
                        place.size * scale,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
