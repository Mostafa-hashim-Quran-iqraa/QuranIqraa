import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../audio/recitation_cubit.dart';
import '../library/library.dart';
import '../mushaf/mushaf_cubit.dart';
import '../mushaf/mushaf_index.dart';
import '../mushaf/mushaf_settings_cubit.dart';
import '../widgets/ayah_text.dart';
import '../widgets/controls.dart';
import 'adhkar_page.dart';
import 'app_settings_page.dart';
import 'audio_library_page.dart';
import 'bookmarks_tab.dart';
import 'duas_page.dart';
import 'jump_sheet.dart';
import 'mistakes_tab.dart';
import 'reader_page.dart';
import 'search_page.dart';
import 'stories_page.dart';
import 'tajweed_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final index = context.select<MushafCubit, MushafIndex>(
      (cubit) => cubit.state.index!,
    );
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
      ),
      child: DefaultTabController(
        length: 4,
        child: Scaffold(
          body: Column(
            children: [
              _Header(index: index),
              Material(
                color: c.background,
                child: TabBar(
                  dividerColor: c.line,
                  indicatorColor: c.primary,
                  indicatorWeight: 3,
                  labelColor: c.primary,
                  unselectedLabelColor: c.textSoft,
                  labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                  labelStyle: rubik(14.5, weight: 600),
                  unselectedLabelStyle: rubik(14.5),
                  tabs: [
                    Tab(text: s.surahs),
                    Tab(text: s.juzs),
                    Tab(text: s.bookmarks),
                    Tab(text: s.mistakes),
                  ],
                ),
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    _Surahs(index: index),
                    _Juzs(index: index),
                    BookmarksTab(index: index),
                    MistakesTab(index: index),
                  ],
                ),
              ),
              _NowPlaying(index: index),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.index});

  final MushafIndex index;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final numbering = context.select<MushafSettingsCubit, String>(
      (cubit) => cubit.state.riwaya.numbering,
    );
    final last = context.select<LibraryCubit, int?>(
      (cubit) => cubit.state.shelf(numbering).lastPage,
    );
    void push(Widget page) =>
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => page));
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF07382B), Color(0xFF0B5642)],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
          child: Column(
            children: [
              Row(
                children: [
                  Image.asset('assets/logo.png', height: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      s.appName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: rubik(20, weight: 700, color: Palette.onDeep),
                    ),
                  ),
                  _HeaderButton(
                    icon: Icons.headphones_rounded,
                    label: s.audioLibrary,
                    onTap: () => push(const AudioLibraryPage()),
                  ),
                  _HeaderButton(
                    icon: Icons.settings_outlined,
                    label: s.settings,
                    onTap: () => push(const AppSettingsPage()),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _Continue(index: index, page: last),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Material(
                      color: const Color(0x1FFFFFFF),
                      borderRadius: BorderRadius.circular(14),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => push(const SearchPage()),
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(start: 12),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.search_rounded,
                                size: 20,
                                color: Palette.onDeep,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  s.searchHint,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: rubik(
                                    14,
                                    color: const Color(0xCCFFFFFF),
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: s.voiceSearch,
                                icon: const Icon(
                                  Icons.mic_rounded,
                                  size: 22,
                                  color: Palette.onDeep,
                                ),
                                onPressed: () =>
                                    push(const SearchPage(byVoice: true)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Tooltip(
                    message: s.jump,
                    child: Material(
                      color: const Color(0x1FFFFFFF),
                      borderRadius: BorderRadius.circular(14),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () async {
                          final page = await showJumpSheet(
                            context,
                            page: last ?? 1,
                          );
                          if (page != null && context.mounted) {
                            openReader(context, page);
                          }
                        },
                        child: const SizedBox.square(
                          dimension: 46,
                          child: Icon(
                            Icons.shortcut_rounded,
                            size: 20,
                            color: Palette.goldOnDeep,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                spacing: 8,
                children: [
                  _Section(
                    icon: Icons.auto_stories_outlined,
                    label: s.stories,
                    onTap: () => push(StoriesPage(index: index)),
                  ),
                  _Section(
                    icon: Icons.graphic_eq_rounded,
                    label: s.tajweed,
                    onTap: () => push(TajweedPage(index: index)),
                  ),
                  _Section(
                    icon: Icons.wb_twilight_rounded,
                    label: s.adhkar,
                    onTap: () => push(const AdhkarPage()),
                  ),
                  _Section(
                    icon: Icons.volunteer_activism_outlined,
                    label: s.duasShort,
                    onTap: () => push(DuasPage(index: index)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderButton extends StatelessWidget {
  const _HeaderButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: onTap,
    icon: Icon(icon, color: Palette.onDeep),
  );
}

/// A door to what is beside the Mushaf.
class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Material(
      color: const Color(0x1FFFFFFF),
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 9, 4, 8),
          child: Column(
            spacing: 3,
            children: [
              Icon(icon, size: 22, color: Palette.goldOnDeep),
              // Four beside each other, whatever the letters' size is.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: rubik(13, weight: 500, color: Palette.onDeep),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Continue extends StatelessWidget {
  const _Continue({required this.index, required this.page});

  final MushafIndex index;
  final int? page;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final page = this.page ?? 1;
    final surah = index.surahAt(page);
    return Material(
      color: const Color(0x14FFFFFF),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(cardRadius),
        side: const BorderSide(color: Color(0x59E5C988)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openReader(context, page),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      this.page == null ? s.startReading : s.continueReading,
                      style: rubik(13, color: Palette.goldOnDeep),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      s.surahName(s.name(surah.nameAr, surah.nameEn)),
                      style: rubik(20, weight: 600, color: Palette.onDeep),
                    ),
                    Text(
                      '${s.page(page)} · ${s.juz(index.juzAt(page))}',
                      style: rubik(13, color: const Color(0xCCFFFFFF)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const CircleAvatar(
                radius: 24,
                backgroundColor: Palette.goldOnDeep,
                child: Icon(Icons.menu_book_rounded, color: Color(0xFF07382B)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Surahs extends StatefulWidget {
  const _Surahs({required this.index});

  final MushafIndex index;

  @override
  State<_Surahs> createState() => _SurahsState();
}

class _SurahsState extends State<_Surahs> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final s = S.of(context);
    final c = context.palette;
    final surahs = widget.index.surahs;
    return Scrollbar(
      child: ListView.builder(
        padding: const EdgeInsets.only(top: 4, bottom: 24),
        itemCount: surahs.length,
        itemBuilder: (context, i) {
          final surah = surahs[i];
          final newJuz = i == 0 || surahs[i - 1].juz != surah.juz;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (newJuz)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
                  child: Text(
                    s.juz(surah.juz),
                    style: rubik(13, weight: 600, color: c.gold),
                  ),
                ),
              InkWell(
                onTap: () => openReader(context, surah.page),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 9,
                  ),
                  child: Row(
                    children: [
                      StarNumber(surah.number),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.surahName(s.name(surah.nameAr, surah.nameEn)),
                              style: rubik(16, weight: 600, color: c.text),
                            ),
                            Text(
                              '${surah.isMadani ? s.madani : s.makki} · ${s.ayahCount(surah.ayahs.length)}',
                              style: rubik(13, color: c.textSoft),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${surah.page}',
                        style: rubik(14, weight: 500, color: c.textFaint),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Juzs extends StatelessWidget {
  const _Juzs({required this.index});

  final MushafIndex index;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final quarters = index.quarters;
    return Scrollbar(
      child: ListView.builder(
        padding: const EdgeInsets.only(bottom: 24),
        itemCount: quarters.length,
        itemBuilder: (context, i) {
          final q = quarters[i];
          final surah = index.surah(q.ayah.surah);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (i == 0 || quarters[i - 1].juz != q.juz)
                Container(
                  margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: c.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.juz(q.juz),
                          style: rubik(15, weight: 600, color: c.primary),
                        ),
                      ),
                      Text(s.page(q.page), style: rubik(13, color: c.primary)),
                    ],
                  ),
                ),
              InkWell(
                onTap: () => openReader(context, q.page),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 9,
                  ),
                  child: Row(
                    children: [
                      _QuarterMark(quarter: q),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              q.text,
                              textDirection: TextDirection.rtl,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: riwayaText(context, 18, c.text),
                            ),
                            Text(
                              s.place(
                                s.name(
                                  surah?.nameAr ?? '',
                                  surah?.nameEn ?? '',
                                ),
                                q.ayah.ayah,
                              ),
                              style: rubik(13, color: c.textSoft),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${q.page}',
                        style: rubik(14, weight: 500, color: c.textFaint),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// A disc that fills as the hizb goes on; its number at the start.
class _QuarterMark extends StatelessWidget {
  const _QuarterMark({required this.quarter});

  final Quarter quarter;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    if (quarter.inHizb == 0) return StarNumber(quarter.hizb);
    return Semantics(
      label: [s.quarter, s.half, s.threeQuarters][quarter.inHizb - 1],
      child: SizedBox.square(
        dimension: 42,
        child: Center(
          child: SizedBox.square(
            dimension: 24,
            child: CustomPaint(
              painter: _Pie(quarter.inHizb / 4, c.gold, c.goldSoft),
            ),
          ),
        ),
      ),
    );
  }
}

class _Pie extends CustomPainter {
  const _Pie(this.part, this.color, this.back);

  final double part;
  final Color color;
  final Color back;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    canvas
      ..drawOval(box, Paint()..color = back)
      ..drawArc(box, -1.5707963, 6.2831853 * part, true, Paint()..color = color)
      ..drawOval(
        box,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke,
      );
  }

  @override
  bool shouldRepaint(_Pie old) =>
      old.part != part || old.color != color || old.back != back;
}

/// The recitation goes on outside the Mushaf: a tap goes back to its page.
class _NowPlaying extends StatelessWidget {
  const _NowPlaying({required this.index});

  final MushafIndex index;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final cubit = context.read<RecitationCubit>();
    final (ayah, playing, reciter) = context.select(
      (RecitationCubit cubit) =>
          (cubit.state.step?.ayah, cubit.state.playing, cubit.state.reciter),
    );
    if (ayah == null) return const SizedBox.shrink();
    final surah = index.surah(ayah.surah);
    return Material(
      color: Palette.player,
      child: InkWell(
        onTap: () => openReader(context, index.pageOf(ayah) ?? 1),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
            child: Row(
              children: [
                IconButton(
                  tooltip: playing ? s.pause : s.play,
                  onPressed: playing ? cubit.pause : cubit.resume,
                  icon: Icon(
                    playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: Palette.onDeep,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.place(
                          s.name(surah?.nameAr ?? '', surah?.nameEn ?? ''),
                          ayah.ayah,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: rubik(14, weight: 600, color: Palette.onDeep),
                      ),
                      Text(
                        s.name(reciter.nameAr, reciter.nameEn),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: rubik(12.5, color: const Color(0xCCFFFFFF)),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: s.stop,
                  onPressed: cubit.stop,
                  icon: const Icon(Icons.close_rounded, color: Palette.onDeep),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
