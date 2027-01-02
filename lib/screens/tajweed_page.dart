import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../audio/recitation_cubit.dart';
import '../audio/reciters.dart';
import '../library/tajweed_guide.dart';
import '../mushaf/mushaf_index.dart';
import '../widgets/controls.dart';
import '../widgets/quran_passage.dart';
import '../widgets/recitation_notices.dart';

/// The rules of tajweed, each with its own page.
class TajweedPage extends StatefulWidget {
  const TajweedPage({required this.index, super.key});

  final MushafIndex index;

  @override
  State<TajweedPage> createState() => _TajweedPageState();
}

class _TajweedPageState extends State<TajweedPage> {
  final _chapters = loadTajweed();

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    return Scaffold(
      appBar: AppBar(title: Text(s.tajweedRulesTitle)),
      body: FutureBuilder(
        future: _chapters,
        builder: (context, loaded) {
          final chapters = loaded.data;
          if (chapters == null) return const SizedBox.shrink();
          final lessons = [for (final chapter in chapters) ...chapter.lessons];
          void open(TajweedLesson lesson) => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => TajweedLessonPage(
                index: widget.index,
                lessons: lessons,
                at: lessons.indexOf(lesson),
              ),
            ),
          );
          return ListView(
            padding: EdgeInsets.fromLTRB(
              16,
              4,
              16,
              24 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            children: [
              Text(s.tajweedHint, style: rubik(13, color: c.textSoft)),
              for (final chapter in chapters) ...[
                SectionTitle(s.name(chapter.titleAr, chapter.titleEn)),
                RowsCard(
                  children: [
                    for (final lesson in chapter.lessons)
                      SettingRow(
                        title: s.name(lesson.titleAr, lesson.titleEn),
                        trailing: Icon(
                          Icons.chevron_right_rounded,
                          color: c.textFaint,
                        ),
                        onTap: () => open(lesson),
                      ),
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// One rule: what it is, its letters, and ayahs to hear it in.
class TajweedLessonPage extends StatefulWidget {
  const TajweedLessonPage({
    required this.index,
    required this.lessons,
    required this.at,
    super.key,
  });

  final MushafIndex index;
  final List<TajweedLesson> lessons;
  final int at;

  @override
  State<TajweedLessonPage> createState() => _TajweedLessonPageState();
}

class _TajweedLessonPageState extends State<TajweedLessonPage> {
  late int _at = widget.at;
  late final _recitation = context.read<RecitationCubit>();

  @override
  void initState() {
    super.initState();
    _recitation;
  }

  /// An example belongs to its rule.
  @override
  void dispose() {
    _recitation.stopGuest();
    super.dispose();
  }

  void _go(int at) {
    _recitation.stopGuest();
    setState(() => _at = at);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final lesson = widget.lessons[_at];
    return Scaffold(
      appBar: AppBar(title: Text(s.name(lesson.titleAr, lesson.titleEn))),
      body: RecitationNotices(
        index: widget.index,
        child: ListView(
          key: ValueKey(_at),
          padding: EdgeInsets.fromLTRB(
            16,
            4,
            16,
            24 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          children: [
            for (final text in s.isArabic ? lesson.textAr : lesson.textEn)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(text, style: rubik(16, color: c.text, height: 1.8)),
              ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: c.goldSoft,
                borderRadius: BorderRadius.circular(cardRadius),
              ),
              child: Column(
                children: [
                  Text(
                    s.letters,
                    style: rubik(13, weight: 500, color: c.textSoft),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    lesson.letters,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    style: rubik(20, weight: 600, color: c.gold, height: 1.7),
                  ),
                ],
              ),
            ),
            SectionTitle(s.examples),
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 4, bottom: 10),
              child: Text(
                s.examplesHint(tajweedTeacher),
                style: rubik(13, color: c.textSoft),
              ),
            ),
            for (final example in lesson.examples)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _ExampleCard(example: example, index: widget.index),
              ),
            const SizedBox(height: 4),
            PreviousNext(at: _at, count: widget.lessons.length, onGo: _go),
          ],
        ),
      ),
    );
  }
}

class _ExampleCard extends StatelessWidget {
  const _ExampleCard({required this.example, required this.index});

  final TajweedExample example;
  final MushafIndex index;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(cardRadius),
        side: BorderSide(color: c.line),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: Text.rich(
                TextSpan(
                  style: hafsText(context, 23, c.text),
                  children: [
                    if (example.before.isNotEmpty)
                      TextSpan(text: '${example.before} '),
                    TextSpan(
                      text: example.words,
                      style: TextStyle(color: c.primary),
                    ),
                    if (example.after.isNotEmpty)
                      TextSpan(text: ' ${example.after}'),
                  ],
                ),
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.name(example.noteAr, example.noteEn),
                        style: rubik(14, weight: 500, color: c.text),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        s.place(
                          s.name(example.surahAr, example.surahEn),
                          example.ayah.ayah,
                        ),
                        style: rubik(12.5, color: c.textSoft),
                      ),
                    ],
                  ),
                ),
                ListenButton(
                  index: index,
                  from: example.ayah,
                  to: example.ayah,
                  by: tajweedTeacher,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
