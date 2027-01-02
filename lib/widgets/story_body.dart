import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../library/adhkar.dart';
import '../library/stories.dart';
import '../mushaf/mushaf_index.dart';
import '../mushaf/mushaf_settings_cubit.dart';
import '../screens/reader_page.dart';
import 'quran_passage.dart';
import 'recitation_notices.dart';

/// The words of a story, with the Quran's own among them.
class StoryBody extends StatelessWidget {
  const StoryBody(this.story, {this.index, super.key});

  final Story story;

  /// To hear the ayahs and open them. Null before the Mushaf is here.
  final MushafIndex? index;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        for (final part in story.parts)
          if (part.quran case final passage?)
            _Words(passage, index)
          else
            Text(
              s.name(part.ar, part.en),
              style: rubik(16, color: c.text, height: 1.8),
            ),
      ],
    );
  }
}

class _Words extends StatelessWidget {
  const _Words(this.passage, this.index);

  final Passage passage;
  final MushafIndex? index;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final riwaya = context.select(
      (MushafSettingsCubit cubit) => cubit.state.riwaya,
    );
    return Container(
      padding: EdgeInsetsDirectional.fromSTEB(
        14,
        8,
        14,
        index == null ? 12 : 4,
      ),
      decoration: BoxDecoration(
        color: c.goldSoft,
        borderRadius: BorderRadius.circular(cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          QuranPassage(passage),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  s.passage(passage),
                  style: rubik(13, color: c.textSoft),
                ),
              ),
              if (index case final index?) ...[
                if (riwaya.playsRecitations)
                  ListenButton(
                    index: index,
                    from: passage.from,
                    to: passage.to,
                  ),
                IconButton(
                  tooltip: s.openInMushaf,
                  onPressed: () =>
                      openHafsAyah(context, index, riwaya, passage.from),
                  icon: Icon(Icons.menu_book_rounded, color: c.primary),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// A short story to read while something downloads.
class StoryCard extends StatefulWidget {
  const StoryCard({super.key});

  @override
  State<StoryCard> createState() => _StoryCardState();
}

class _StoryCardState extends State<StoryCard> {
  late final _turn = StoryTurn(context.read());
  final _stories = loadStories();

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    return Material(
      color: c.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(cardRadius),
        side: BorderSide(color: c.line),
      ),
      child: FutureBuilder(
        future: _stories,
        builder: (context, loaded) {
          final prophets = loaded.data;
          if (prophets == null) return const SizedBox.expand();
          final all = [for (final prophet in prophets) ...prophet.stories];
          final story = all[_turn.now % all.length];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Scrollbar(
                  key: ValueKey(story),
                  child: SingleChildScrollView(
                    primary: true,
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          s.name(story.ofAr, story.ofEn),
                          style: rubik(13, weight: 600, color: c.gold),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.name(story.titleAr, story.titleEn),
                          style: rubik(19, weight: 600, color: c.text),
                        ),
                        const SizedBox(height: 12),
                        StoryBody(story),
                      ],
                    ),
                  ),
                ),
              ),
              Divider(height: 1, color: c.line),
              TextButton(
                onPressed: () => setState(_turn.next),
                child: Text(s.anotherStory),
              ),
            ],
          );
        },
      ),
    );
  }
}
