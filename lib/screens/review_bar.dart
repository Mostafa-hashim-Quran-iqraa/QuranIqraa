import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../voice/review_cubit.dart';
import 'recitation_bar.dart';

/// Under the Mushaf while a reader is followed.
class ReviewBar extends StatelessWidget {
  const ReviewBar({super.key});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final cubit = context.read<ReviewCubit>();
    return BlocBuilder<ReviewCubit, ReviewState>(
      buildWhen: (a, b) =>
          a.stage != b.stage ||
          a.hides != b.hides ||
          a.mistakes != b.mistakes ||
          (a.reading == null) != (b.reading == null),
      builder: (context, state) {
        final listening = state.stage == ReviewStage.listening;
        return Material(
          color: Palette.player,
          elevation: 2,
          shape: const StadiumBorder(
            side: BorderSide(color: Palette.playerLine),
          ),
          child: SizedBox(
            height: RecitationBar.height,
            child: Row(
              children: [
                const SizedBox(width: 18),
                Icon(
                  Icons.fiber_manual_record,
                  size: 12,
                  color: listening ? Palette.dark.danger : Palette.playerLine,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    !listening
                        ? s.voiceOpening
                        : state.mistakes > 0
                        ? s.reviewMistakes(state.mistakes)
                        : state.reading == null
                        ? s.reviewStart
                        : s.reviewFollowing,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: rubik(13.5, color: Palette.onDeep),
                  ),
                ),
                if (state.hides)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 100),
                    child: TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: Palette.dark.gold,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      onPressed: listening ? cubit.showWord : null,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(s.showWord),
                      ),
                    ),
                  ),
                IconButton(
                  tooltip: state.hides ? s.showAyahs : s.hideAyahs,
                  onPressed: () => cubit.hide(!state.hides),
                  icon: Icon(
                    state.hides
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                    color: state.hides ? Palette.dark.gold : Palette.onDeep,
                  ),
                ),
                IconButton(
                  tooltip: s.reviewEnd,
                  onPressed: cubit.finish,
                  icon: const Icon(Icons.stop_rounded, color: Palette.onDeep),
                ),
                const SizedBox(width: 4),
              ],
            ),
          ),
        );
      },
    );
  }
}
