import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:quran_lib/quran_lib.dart';

import '../mushaf/mushaf_index.dart';
import '../mushaf/mushaf_settings.dart';
import '../mushaf/riwaya.dart';
import '../widgets/keep_awake.dart';
import '../widgets/status_views.dart';
import 'mushaf_sdk.dart';

/// `quran_lib`, and the only file that knows it.
class QuranLibSdk implements MushafSdk {
  static const _versions = {
    Riwaya.hafs: QuranConstants.versionKingFahd1441,
    Riwaya.hafsTajweed: QuranConstants.versionKingFahd1441Colored,
    Riwaya.shubah: QuranConstants.versionShubah,
    Riwaya.duri: QuranConstants.versionDuri,
    Riwaya.susi: QuranConstants.versionSusi,
    Riwaya.qalun: QuranConstants.versionQalun,
    Riwaya.warsh: QuranConstants.versionWarsh,
  };

  /// The SDK's Hafs is drawn with a font for each page, so its texts are in
  /// Shubah's: it has all their marks in their places.
  static const _fonts = {
    Riwaya.hafs: 'QuranRiwayaShubah',
    Riwaya.hafsTajweed: 'QuranRiwayaShubah',
    Riwaya.shubah: 'QuranRiwayaShubah',
    Riwaya.duri: 'QuranRiwayaDuri',
    Riwaya.susi: 'QuranRiwayaSusi',
    Riwaya.qalun: 'QuranRiwayaQalun',
    Riwaya.warsh: 'QuranRiwayaWarsh',
  };

  final _indexes = <String, Future<MushafIndex>>{};

  @override
  Set<Riwaya> get available => _versions.keys.toSet();

  @override
  bool get supportsFrames => true;

  @override
  String fontFamily(Riwaya riwaya) => 'packages/quran_lib/${_fonts[riwaya]!}';

  int _version(Riwaya riwaya) => _versions[riwaya]!;

  @override
  Stream<SdkSetup> prepare(Riwaya riwaya) {
    final setup = QuranSetupController();
    late final StreamController<SdkSetup> states;
    void finish(SdkSetup state) {
      if (states.isClosed) return;
      states.add(state);
      unawaited(states.close());
    }

    void report() {
      if (states.isClosed) return;
      switch (setup.state) {
        case QuranSetupIdle():
          break;
        case QuranSetupDownloading(:final progress):
          states.add(SdkPreparing(progress / 100));
        case QuranSetupExtracting():
          states.add(const SdkPreparing());
        case QuranSetupDone():
          finish(const SdkReady());
        case QuranSetupError():
          finish(const SdkFailed());
      }
    }

    states = StreamController(
      onListen: () async {
        setup.addListener(report);
        try {
          await setup.checkAndSetup(_version(riwaya));
        } on Object {
          finish(const SdkFailed());
        }
      },
      onCancel: setup.dispose,
    );
    return states.stream;
  }

  @override
  Future<MushafIndex> index(Riwaya riwaya) {
    final key = riwaya.numbering;
    return _indexes[key] ??= _read(_version(riwaya))
        .onError((Object e, StackTrace s) {
          // Asked for again the next time.
          _indexes.remove(key);
          Error.throwWithStackTrace(e, s);
        });
  }

  Future<MushafIndex> _read(int version) async {
    final data = await QuranLib.repository.getQuranData(version: version);
    if (data.isEmpty) throw StateError('The Mushaf has no data');
    final quarters = await QuranLib.search.getQuarters(version: version);
    return MushafIndex(
      surahs: [
        for (final s in data.suras)
          Surah(
            number: s.id ?? 0,
            nameAr: s.nameAr ?? '',
            nameEn: s.nameEn ?? '',
            ayahs: [
              for (final a in s.ayas)
                Ayah(
                  ref: AyahRef(s.id ?? 0, a.aya ?? 0),
                  page: a.page ?? 1,
                  juz: a.chapterId ?? 1,
                  text: a.text ?? '',
                  plain: a.ayaText ?? '',
                ),
            ],
          ),
      ],
      quarters: [
        for (final q in quarters)
          Quarter(
            number: q.number,
            ayah: AyahRef(q.surahId, q.aya),
            page: q.page,
            text: q.firstAyaText,
          ),
      ],
    );
  }

  @override
  Future<List<WordRef>> words(Riwaya riwaya, int page) async {
    final pages = await QuranLib.repository.getQuranPages(
      version: _version(riwaya),
    );
    return [
      if (page >= 1 && page <= pages.length)
        for (final line in pages[page - 1].lines)
          for (final word in line.words)
            if (!word.isAyahNumber) _ref(word),
    ];
  }

  static WordRef _ref(WordModel word) =>
      WordRef(AyahRef(word.surahId, word.ayah), word.word, word.wordText);

  @override
  MushafTurner turner() => _Turner();

  @override
  Widget pages({
    Key? key,
    required MushafSettings settings,
    required int page,
    MushafTurner? turner,
    AyahRef? highlighted,
    List<AyahRef> bookmarks = const [],
    Set<String> mistakes = const {},
    Set<String> hidden = const {},
    String? reading,
    ValueChanged<int>? onPage,
    VoidCallback? onTap,
    AyahPressed? onAyahPressed,
    ValueChanged<WordRef>? onMistake,
    Alignment status = Alignment.center,
  }) {
    final c = settings.colors;
    // The SDK tells of the page's tap after the word's.
    var taken = false;
    return MediaQuery.withNoTextScaling(
      key: key,
      // The pages turn from right to left in every language.
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: QuranPageCanvasModeScreen(
          quranPagesVersion: _version(settings.riwaya),
          pageToOpen: page,
          navigator: (turner as _Turner?)?.navigator,
          fontScale: settings.fontScale,
          isFontBold: settings.bold,
          showHeader: settings.showHeader,
          showQuarterToast: settings.quarterMessage,
          pageBackground: c[MushafPart.background],
          fontColor: c[MushafPart.text],
          suraHeaderColor: c[MushafPart.suraHeader],
          suraNameColor: c[MushafPart.suraName],
          suraFrame: QuranSuraFrame.values.byName(settings.suraFrame.name),
          pageBorder: QuranPageBorder.values.byName(settings.pageBorder.name),
          pageBorderColor: c[MushafPart.pageBorder],
          ayahNumberColor: c[MushafPart.ayahNumber],
          headerColor: c[MushafPart.pageHeader],
          highlightColor: c[MushafPart.selection],
          bookmarkHighlightColor: c[MushafPart.bookmark],
          bookmarkedAyas: [
            if (settings.showBookmarks)
              for (final b in bookmarks) (b.surah, b.ayah),
          ],
          surahIdToHighlight: highlighted?.surah ?? -1,
          ayaNumberInSuraToHighlight: highlighted?.ayah ?? -1,
          loadingBuilder: (_, progress) => KeepAwake(
            on: progress != null,
            child: MushafLoading(
              progress: progress,
              alignment: status,
              background: c[MushafPart.background],
              color: c[MushafPart.suraHeader],
            ),
          ),
          errorBuilder: (_, retry) => ColoredBox(
            color: c[MushafPart.background],
            child: LoadFailed(
              onRetry: retry,
              color: c[MushafPart.text],
              alignment: status,
            ),
          ),
          hiddenWordLocations: hidden,
          focusedWordLocation: reading,
          focusedWordColor: c[MushafPart.selection],
          errorWordLocations: mistakes,
          errorHighlightColor: settings.night
              ? const Color(0xFFFF7A70)
              : const Color(0xFFD32F2F),
          // The letters there keep the colours of the tajweed.
          errorBackgroundColor: settings.riwaya == Riwaya.hafsTajweed
              ? const Color(0x40E53935)
              : null,
          onWordClicked: (word, _) {
            if (word.isAyahNumber || !mistakes.contains(_ref(word).location)) {
              return;
            }
            taken = true;
            onMistake?.call(_ref(word));
          },
          onPageTap: () {
            if (!taken) onTap?.call();
            taken = false;
          },
          onPageChanged: onPage,
          onWordLongPressed: (_, word, rect, _, _, _) => onAyahPressed?.call(
            AyahRef(word.surahId, word.ayah),
            word.isAyahNumber ? null : _ref(word),
            rect,
          ),
        ),
      ),
    );
  }
}

class _Turner implements MushafTurner {
  final navigator = QuranPageNavigator();

  @override
  void goTo(int page) => navigator.goToPage(page);

  @override
  void dispose() => navigator.dispose();
}
