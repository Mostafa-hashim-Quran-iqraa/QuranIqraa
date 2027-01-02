import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../library/stories.dart';
import '../mushaf/mushaf_index.dart';
import '../widgets/controls.dart';
import '../widgets/recitation_notices.dart';
import '../widgets/story_body.dart';

/// The stories of the prophets, each with its own page.
class StoriesPage extends StatefulWidget {
  const StoriesPage({required this.index, super.key});

  final MushafIndex index;

  @override
  State<StoriesPage> createState() => _StoriesPageState();
}

class _StoriesPageState extends State<StoriesPage> {
  final _prophets = loadStories();

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    return Scaffold(
      appBar: AppBar(title: Text(s.storiesTitle)),
      body: FutureBuilder(
        future: _prophets,
        builder: (context, loaded) {
          final prophets = loaded.data;
          if (prophets == null) return const SizedBox.shrink();
          final stories = [for (final prophet in prophets) ...prophet.stories];
          void open(Story story) => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => StoryPage(
                index: widget.index,
                stories: stories,
                at: stories.indexOf(story),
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
              Text(s.storiesHint, style: rubik(13, color: c.textSoft)),
              for (final prophet in prophets) ...[
                SectionTitle(s.name(prophet.nameAr, prophet.nameEn)),
                RowsCard(
                  children: [
                    for (final story in prophet.stories)
                      SettingRow(
                        title: s.name(story.titleAr, story.titleEn),
                        trailing: Icon(
                          Icons.chevron_right_rounded,
                          color: c.textFaint,
                        ),
                        onTap: () => open(story),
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

class StoryPage extends StatefulWidget {
  const StoryPage({
    required this.index,
    required this.stories,
    required this.at,
    super.key,
  });

  final MushafIndex index;
  final List<Story> stories;
  final int at;

  @override
  State<StoryPage> createState() => _StoryPageState();
}

class _StoryPageState extends State<StoryPage> {
  late int _at = widget.at;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final story = widget.stories[_at];
    return Scaffold(
      appBar: AppBar(title: Text(s.name(story.titleAr, story.titleEn))),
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
            Text(
              s.name(story.ofAr, story.ofEn),
              style: rubik(14, weight: 600, color: c.gold),
            ),
            const SizedBox(height: 10),
            StoryBody(story, index: widget.index),
            const SizedBox(height: 24),
            PreviousNext(
              at: _at,
              count: widget.stories.length,
              onGo: (at) => setState(() => _at = at),
            ),
          ],
        ),
      ),
    );
  }
}
