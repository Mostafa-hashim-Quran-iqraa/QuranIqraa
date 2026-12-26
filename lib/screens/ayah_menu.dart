import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../library/library.dart';
import '../mushaf/mushaf_index.dart';
import '../widgets/controls.dart';
import 'mistake_sheets.dart';
import 'tags_sheet.dart';

/// What can be done with an ayah, beside it. It goes over the whole page.
class AyahMenu extends StatelessWidget {
  const AyahMenu({
    required this.index,
    required this.numbering,
    required this.ayah,
    required this.word,
    required this.place,
    required this.onPlay,
    required this.onClose,
    super.key,
  });

  final MushafIndex index;
  final String numbering;
  final AyahRef ayah;

  /// Null when the ayah's number was pressed.
  final WordRef? word;

  /// The pressed word, on the screen.
  final Rect place;

  /// Null when the riwaya has no recitations yet.
  final VoidCallback? onPlay;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final library = context.watch<LibraryCubit>();
    final saved = library.state.shelf(numbering).ofAyah(ayah);
    final surah = index.surah(ayah.surah);
    final name = s.place(
      s.name(surah?.nameAr ?? '', surah?.nameEn ?? ''),
      ayah.ayah,
    );
    final page = index.pageOf(ayah) ?? 1;
    // Always with its Arabic place: the ayah is in Arabic.
    final text =
        '﴿${index.ayah(ayah)?.text.trim() ?? ''}﴾\n[${surah?.nameAr ?? ''}: ${ayah.ayah}]';
    void act(VoidCallback action) {
      onClose();
      action();
    }

    return CustomSingleChildLayout(
      delegate: _Beside(place, MediaQuery.viewPaddingOf(context)),
      child: Material(
        color: c.surface,
        elevation: 8,
        shadowColor: const Color(0x55000000),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide(color: c.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicWidth(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                color: c.primarySoft,
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  name,
                  textAlign: TextAlign.center,
                  style: rubik(13, weight: 600, color: c.primary),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (onPlay case final onPlay?)
                    _Action(
                      icon: Icons.play_arrow_rounded,
                      label: s.play,
                      onTap: () => act(onPlay),
                    ),
                  if (word case final word?)
                    _Action(
                      icon: Icons.spellcheck_rounded,
                      label: s.mistakeShort,
                      color: c.danger,
                      onTap: () => act(
                        () => showMistakePicker(
                          context,
                          numbering: numbering,
                          word: word,
                          page: page,
                        ),
                      ),
                    ),
                  _Action(
                    icon: saved == null
                        ? Icons.star_border_rounded
                        : Icons.star_rounded,
                    label: s.bookmark,
                    color: saved == null ? null : c.gold,
                    onTap: () => act(
                      () => library.toggle(numbering, page: page, ayah: ayah),
                    ),
                  ),
                  _Action(
                    icon: Icons.sell_outlined,
                    label: s.tag,
                    onTap: () => act(
                      () => showTagPicker(
                        context,
                        numbering: numbering,
                        bookmark:
                            saved ??
                            Bookmark(
                              page: page,
                              ayah: ayah,
                              date: DateTime.now(),
                            ),
                        overMushaf: true,
                      ),
                    ),
                  ),
                  _Action(
                    icon: Icons.copy_rounded,
                    label: s.copy,
                    onTap: () => act(() {
                      unawaited(Clipboard.setData(ClipboardData(text: text)));
                      showMessage(context, s.copied);
                    }),
                  ),
                  _Action(
                    icon: Icons.share_rounded,
                    label: s.share,
                    onTap: () => act(
                      () => SharePlus.instance.share(
                        ShareParams(text: text, sharePositionOrigin: place),
                      ),
                    ),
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

class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String label;
  final Color? color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return Flexible(
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 62,
          height: 62,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 24, color: color ?? c.text),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                textScaler: TextScaler.noScaling,
                style: rubik(11.5, color: c.textSoft),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Above the word, or under it when there is no room.
class _Beside extends SingleChildLayoutDelegate {
  const _Beside(this.place, this.padding);

  final Rect place;
  final EdgeInsets padding;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.loose(
        Size(constraints.maxWidth - 16, constraints.maxHeight),
      );

  @override
  Offset getPositionForChild(Size size, Size child) {
    final above = place.top - child.height - 10;
    final y = above >= padding.top + 8 ? above : place.bottom + 10;
    return Offset(
      (place.center.dx - child.width / 2).clamp(
        8.0,
        math.max(8.0, size.width - child.width - 8),
      ),
      y.clamp(8.0, math.max(8.0, size.height - child.height - 8)),
    );
  }

  @override
  bool shouldRelayout(_Beside old) =>
      old.place != place || old.padding != padding;
}
