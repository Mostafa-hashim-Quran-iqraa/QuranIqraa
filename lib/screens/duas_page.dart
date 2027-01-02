import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../audio/recitation_cubit.dart';
import '../library/adhkar.dart';
import '../mushaf/mushaf_index.dart';
import '../mushaf/mushaf_settings_cubit.dart';
import '../widgets/controls.dart';
import '../widgets/quran_passage.dart';
import '../widgets/recitation_notices.dart';
import 'reader_page.dart';

/// The duas of the Quran by what they ask for.
class DuasPage extends StatefulWidget {
  const DuasPage({required this.index, super.key});

  final MushafIndex index;

  @override
  State<DuasPage> createState() => _DuasPageState();
}

class _DuasPageState extends State<DuasPage> {
  final _duas = loadDuas();
  int _group = 0;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.duas)),
      body: RecitationNotices(
        index: widget.index,
        child: FutureBuilder(
          future: _duas,
          builder: (context, loaded) {
            final groups = loaded.data;
            if (groups == null) return const SizedBox.shrink();
            final duas = groups[_group].duas;
            return Column(
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                  child: Row(
                    spacing: 8,
                    children: [
                      for (final (i, group) in groups.indexed)
                        PillChip(
                          label: s.name(group.nameAr, group.nameEn),
                          selected: i == _group,
                          onTap: () => setState(() => _group = i),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    key: ValueKey(_group),
                    padding: EdgeInsets.fromLTRB(
                      16,
                      4,
                      16,
                      24 + MediaQuery.viewPaddingOf(context).bottom,
                    ),
                    itemCount: duas.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) =>
                        _DuaCard(dua: duas[i], index: widget.index),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DuaCard extends StatelessWidget {
  const _DuaCard({required this.dua, required this.index});

  final Dua dua;
  final MushafIndex index;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final passage = dua.passage;
    final riwaya = context.select(
      (MushafSettingsCubit cubit) => cubit.state.riwaya,
    );
    final here = context.select(
      (RecitationCubit cubit) => passage.has(cubit.state.step?.ayah),
    );
    final who = s.name(dua.whoAr, dua.whoEn);
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(cardRadius),
        side: BorderSide(color: here ? c.primary : c.line),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (who.isNotEmpty)
              Text(who, style: rubik(13, weight: 600, color: c.gold)),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: QuranPassage(passage),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    s.passage(passage),
                    style: rubik(13, color: c.textSoft),
                  ),
                ),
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
            ),
          ],
        ),
      ),
    );
  }
}
