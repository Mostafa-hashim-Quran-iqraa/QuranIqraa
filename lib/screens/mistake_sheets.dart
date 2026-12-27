import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../audio/recitation_cubit.dart';
import '../library/library.dart';
import '../library/mistake.dart';
import '../library/tajweed.dart';
import '../mushaf/mushaf_index.dart';
import '../mushaf/mushaf_settings_cubit.dart';
import '../widgets/ayah_text.dart';
import '../widgets/app_sheet.dart';
import '../widgets/controls.dart';

/// Marks a mistake on [word]: the rule, then its kind when it has some.
Future<void> showMistakePicker(
  BuildContext context, {
  required String numbering,
  required WordRef word,
  required int page,
}) async {
  // The ayah's menu, which asks, is gone before the answer.
  final screen = Navigator.of(context).context;
  final picked = await showAppSheet<(TajweedRule, TajweedKind?)>(
    screen,
    title: S.of(context).addMistake,
    overMushaf: true,
    builder: (_) => _RulePicker(word: word),
  );
  if (picked == null || !screen.mounted) return;
  final (rule, kind) = picked;
  screen.read<LibraryCubit>().addMistake(
    numbering,
    Mistake(
      word: word,
      page: page,
      rule: rule,
      kind: kind,
      date: DateTime.now(),
    ),
  );
  showMessage(screen, S.of(screen).mistakeAdded);
}

class _RulePicker extends StatefulWidget {
  const _RulePicker({required this.word});

  final WordRef word;

  @override
  State<_RulePicker> createState() => _RulePickerState();
}

class _RulePickerState extends State<_RulePicker> {
  /// The rule whose kinds show.
  TajweedRule? _rule;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final rule = _rule;
    void pick(TajweedRule rule, [TajweedKind? kind]) =>
        Navigator.of(context).pop((rule, kind));
    return PopScope(
      canPop: rule == null,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) setState(() => _rule = null);
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Word(widget.word),
          const SizedBox(height: 8),
          if (rule != null)
            Row(
              children: [
                IconButton(
                  tooltip: s.back,
                  onPressed: () => setState(() => _rule = null),
                  icon: Icon(Icons.arrow_back_rounded, color: c.primary),
                ),
                Expanded(
                  child: Text(
                    s.name(rule.nameAr, rule.nameEn),
                    style: rubik(15, weight: 600, color: c.primary),
                  ),
                ),
              ],
            )
          else
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(s.whichRule, style: rubik(13.5, color: c.textSoft)),
            ),
          Flexible(
            child: SingleChildScrollView(
              // Each list starts from its top.
              key: ValueKey(rule?.id),
              child: RowsCard(
                children: rule == null
                    ? [
                        for (final r in tajweedRules)
                          SettingRow(
                            title: s.name(r.nameAr, r.nameEn),
                            trailing: r.kinds.isEmpty
                                ? null
                                : Icon(
                                    Icons.chevron_right_rounded,
                                    color: c.textFaint,
                                  ),
                            onTap: () => r.kinds.isEmpty
                                ? pick(r)
                                : setState(() => _rule = r),
                          ),
                      ]
                    : [
                        for (final k in rule.kinds)
                          SettingRow(
                            title: s.name(k.nameAr, k.nameEn),
                            onTap: () => pick(rule, k),
                          ),
                        SettingRow(
                          title: s.unsureKind,
                          onTap: () => pick(rule),
                        ),
                      ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Word extends StatelessWidget {
  const _Word(this.word);

  final WordRef word;

  @override
  Widget build(BuildContext context) => Text(
    word.text,
    textAlign: TextAlign.center,
    textDirection: TextDirection.rtl,
    style: riwayaText(context, 32, context.palette.danger),
  );
}

/// The mistakes on [word]: hear its ayah, correct them, or delete them. Those
/// that were heard are corrected by [onRecite].
Future<void> showMistakes(
  BuildContext context, {
  required MushafIndex index,
  required String numbering,
  required WordRef word,
  required VoidCallback onRecite,
  bool overMushaf = false,
  VoidCallback? onOpen,
}) => showAppSheet<void>(
  context,
  title: S.of(context).mistakeTitle,
  overMushaf: overMushaf,
  builder: (_) => _WordMistakes(
    index: index,
    numbering: numbering,
    word: word,
    onRecite: onRecite,
    onOpen: onOpen,
  ),
);

class _WordMistakes extends StatelessWidget {
  const _WordMistakes({
    required this.index,
    required this.numbering,
    required this.word,
    required this.onRecite,
    required this.onOpen,
  });

  final MushafIndex index;
  final String numbering;
  final WordRef word;
  final VoidCallback onRecite;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final library = context.watch<LibraryCubit>();
    final mistakes = library.state.shelf(numbering).mistakesOn(word);
    final surah = index.surah(word.ayah.surah);
    final plays = context.select<MushafSettingsCubit, bool>(
      (cubit) => cubit.state.riwaya.playsRecitations,
    );
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Word(word),
          Text(
            s.place(
              s.name(surah?.nameAr ?? '', surah?.nameEn ?? ''),
              word.ayah.ayah,
            ),
            textAlign: TextAlign.center,
            style: rubik(13, color: c.textSoft),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            decoration: BoxDecoration(
              color: c.field,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              index.ayah(word.ayah)?.text.trim() ?? '',
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: riwayaText(context, 19, c.text),
            ),
          ),
          if (plays) ...[
            const SizedBox(height: 12),
            _Listen(index: index, ayah: word.ayah),
          ],
          const SizedBox(height: 12),
          if (mistakes.isNotEmpty)
            RowsCard(
              children: [
                for (final m in mistakes)
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 6, 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 6),
                              Text.rich(
                                TextSpan(
                                  text: s.mistake(m),
                                  children: [
                                    if (m.automatic)
                                      TextSpan(
                                        text: ' · ${s.automatic}',
                                        style: TextStyle(color: c.gold),
                                      ),
                                  ],
                                ),
                                style: rubik(14, weight: 500, color: c.text),
                              ),
                              CorrectButton(
                                numbering: numbering,
                                mistake: m,
                                labelled: true,
                                onRecite: () {
                                  Navigator.of(context).pop();
                                  onRecite();
                                },
                              ),
                              if (m.needsReciting)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Text(
                                    s.reciteAgainHint,
                                    style: rubik(12.5, color: c.textSoft),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (!m.needsReciting)
                          IconButton(
                            tooltip: s.delete,
                            onPressed: () {
                              library.removeMistake(numbering, m);
                              if (mistakes.length == 1) {
                                Navigator.of(context).pop();
                              }
                            },
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              color: c.textFaint,
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          if (onOpen case final onOpen?)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: TextButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                  onOpen();
                },
                icon: const Icon(Icons.menu_book_rounded, size: 20),
                label: Text(s.openInMushaf),
              ),
            ),
        ],
      ),
    );
  }
}

/// Plays the one ayah, and stops after it.
class _Listen extends StatefulWidget {
  const _Listen({required this.index, required this.ayah});

  final MushafIndex index;
  final AyahRef ayah;

  @override
  State<_Listen> createState() => _ListenState();
}

class _ListenState extends State<_Listen> {
  /// Said here: a message at the bottom would be behind the sheet.
  bool _failed = false;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    return BlocConsumer<RecitationCubit, RecitationState>(
      listenWhen: (a, b) => a.notice != b.notice && b.notice != null,
      listener: (_, _) => setState(() => _failed = true),
      builder: (context, state) {
        final cubit = context.read<RecitationCubit>();
        final here = state.step?.ayah == widget.ayah;
        final playing = here && state.playing;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton.icon(
              onPressed: () {
                setState(() => _failed = false);
                if (playing) {
                  cubit.pause();
                } else {
                  cubit.playOnly(widget.index, widget.ayah);
                }
              },
              icon: Icon(
                playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              ),
              label: Text(playing ? s.pause : s.hearAyah),
            ),
            if (_failed)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  s.offline,
                  textAlign: TextAlign.center,
                  style: rubik(12.5, color: c.danger),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Marks the mistake as corrected, or as not after all. One that was heard is
/// recited again instead.
class CorrectButton extends StatelessWidget {
  const CorrectButton({
    required this.numbering,
    required this.mistake,
    required this.onRecite,
    this.labelled = false,
    super.key,
  });

  final String numbering;
  final Mistake mistake;
  final VoidCallback onRecite;

  /// With its text, not the icon alone.
  final bool labelled;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final recites = mistake.needsReciting;
    final label = recites
        ? s.reciteAgain
        : mistake.isOpen
        ? s.markCorrected
        : s.markWrong;
    final icon = Icon(
      recites
          ? Icons.mic_none_rounded
          : mistake.isOpen
          ? Icons.check_circle_outline_rounded
          : Icons.check_circle_rounded,
      size: labelled ? 20 : 28,
      color: c.primary,
    );
    final press = recites
        ? onRecite
        : () => context.read<LibraryCubit>().correct(
            numbering,
            mistake,
            mistake.isOpen ? DateTime.now() : null,
          );
    return labelled
        ? TextButton.icon(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: press,
            icon: icon,
            label: Text(label),
          )
        : IconButton(tooltip: label, onPressed: press, icon: icon);
  }
}
