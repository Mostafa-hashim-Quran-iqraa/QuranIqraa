import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../audio/recitation_audio.dart';
import '../audio/recitation_cubit.dart';
import '../audio/reciters.dart';
import '../mushaf/mushaf_index.dart';
import 'controls.dart';

/// Says on its page why an ayah did not play.
class RecitationNotices extends StatelessWidget {
  const RecitationNotices({
    required this.index,
    required this.child,
    super.key,
  });

  final MushafIndex index;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      BlocListener<RecitationCubit, RecitationState>(
        // Another page over this one tells it itself.
        listenWhen: (a, b) =>
            a.notice != b.notice &&
            b.notice != null &&
            (ModalRoute.of(context)?.isCurrent ?? true),
        listener: (context, state) {
          final s = S.of(context);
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
        child: child,
      );
}

/// Plays from [from] to [to], and pauses while one of them is recited.
class ListenButton extends StatelessWidget {
  const ListenButton({
    required this.index,
    required this.from,
    required this.to,
    this.by,
    super.key,
  });

  final MushafIndex index;
  final AyahRef from;
  final AyahRef to;

  /// In place of the reader's reciter.
  final Reciter? by;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final playing = context.select((RecitationCubit cubit) {
      final ayah = cubit.state.step?.ayah;
      return cubit.state.playing &&
          ayah != null &&
          ayah.compareTo(from) >= 0 &&
          ayah.compareTo(to) <= 0;
    });
    return IconButton(
      tooltip: playing ? s.pause : s.hearAyah,
      onPressed: () {
        final cubit = context.read<RecitationCubit>();
        playing ? cubit.pause() : cubit.playOnly(index, from, to: to, by: by);
      },
      icon: Icon(
        playing
            ? Icons.pause_circle_rounded
            : Icons.play_circle_outline_rounded,
        size: 28,
        color: context.palette.primary,
      ),
    );
  }
}
