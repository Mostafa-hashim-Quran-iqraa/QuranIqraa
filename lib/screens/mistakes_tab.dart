import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../library/library.dart';
import '../library/mistake.dart';
import '../mushaf/mushaf_index.dart';
import '../mushaf/mushaf_settings_cubit.dart';
import '../widgets/ayah_text.dart';
import '../widgets/controls.dart';
import '../widgets/status_views.dart';
import 'mistake_sheets.dart';
import 'reader_page.dart';

/// The marked mistakes: those still to correct, and the corrected ones.
class MistakesTab extends StatefulWidget {
  const MistakesTab({required this.index, super.key});

  final MushafIndex index;

  @override
  State<MistakesTab> createState() => _MistakesTabState();
}

class _MistakesTabState extends State<MistakesTab> {
  bool _open = true;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final numbering = context.select<MushafSettingsCubit, String>(
      (cubit) => cubit.state.riwaya.numbering,
    );
    final all = context.select<LibraryCubit, List<Mistake>>(
      (cubit) => cubit.state.shelf(numbering).mistakes,
    );
    if (all.isEmpty) {
      return EmptyState(
        icon: Icons.spellcheck_rounded,
        title: s.noMistakes,
        hint: s.noMistakesHint,
      );
    }
    int count(bool open) => all.where((m) => m.isOpen == open).length;
    final shown = [...all.where((m) => m.isOpen == _open)];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Segments(
          values: const [true, false],
          selected: _open,
          label: (open) =>
              '${open ? s.toCorrect : s.corrected} (${count(open)})',
          onSelected: (open) => setState(() => _open = open),
        ),
        const SizedBox(height: 16),
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: EmptyState(
              icon: Icons.task_alt_rounded,
              title: _open ? s.allCorrected : s.noneCorrected,
            ),
          )
        else
          RowsCard(
            children: [
              for (final mistake in shown)
                _MistakeRow(
                  index: widget.index,
                  numbering: numbering,
                  mistake: mistake,
                ),
            ],
          ),
      ],
    );
  }
}

class _MistakeRow extends StatelessWidget {
  const _MistakeRow({
    required this.index,
    required this.numbering,
    required this.mistake,
  });

  final MushafIndex index;
  final String numbering;
  final Mistake mistake;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final surah = index.surah(mistake.word.ayah.surah);
    void recite() => openReader(
      context,
      mistake.page,
      ayah: mistake.word.ayah,
      review: true,
    );
    return InkWell(
      onTap: () => showMistakes(
        context,
        index: index,
        numbering: numbering,
        word: mistake.word,
        onOpen: () =>
            openReader(context, mistake.page, ayah: mistake.word.ayah),
        onRecite: recite,
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 6, 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mistake.word.text,
                    textDirection: TextDirection.rtl,
                    style: riwayaText(
                      context,
                      22,
                      mistake.isOpen ? c.danger : c.text,
                    ),
                  ),
                  Text.rich(
                    TextSpan(
                      text: s.mistake(mistake),
                      children: [
                        if (mistake.automatic)
                          TextSpan(
                            text: ' · ${s.automatic}',
                            style: TextStyle(color: c.gold),
                          ),
                      ],
                    ),
                    style: rubik(14, weight: 500, color: c.text),
                  ),
                  Text(
                    '${s.place(s.name(surah?.nameAr ?? '', surah?.nameEn ?? ''), mistake.word.ayah.ayah)} · ${s.page(mistake.page)}',
                    style: rubik(12.5, color: c.textSoft),
                  ),
                ],
              ),
            ),
            CorrectButton(
              numbering: numbering,
              mistake: mistake,
              onRecite: recite,
            ),
          ],
        ),
      ),
    );
  }
}
