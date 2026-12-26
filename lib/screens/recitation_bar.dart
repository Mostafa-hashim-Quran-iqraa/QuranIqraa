import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../audio/recitation_cubit.dart';
import '../mushaf/mushaf_index.dart';
import 'audio_library_page.dart';

/// Under the Mushaf: playing, the place in the Mushaf, and the audio library.
class RecitationBar extends StatelessWidget {
  const RecitationBar({
    required this.page,
    required this.onPage,
    required this.onPlay,
    required this.onPanel,
    required this.onReview,
    super.key,
  });

  static const height = 52.0;

  final int page;
  final ValueChanged<int> onPage;
  final VoidCallback onPlay;
  final VoidCallback onPanel;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final (playing, loading) = context.select(
      (RecitationCubit cubit) => (cubit.state.playing, cubit.state.loading),
    );
    return SizedBox(
      height: height,
      child: Row(
        children: [
          _Pill(
            width: height,
            color: playing ? Palette.light.primaryDeep : Palette.player,
            tooltip: playing ? s.pause : s.play,
            onTap: playing ? context.read<RecitationCubit>().pause : onPlay,
            child: !playing
                ? const Icon(
                    Icons.play_arrow_rounded,
                    size: 28,
                    color: Palette.onDeep,
                  )
                : loading
                ? const SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Palette.onDeep,
                    ),
                  )
                : const _Wave(),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _PagePill(page: page, onPage: onPage, onTap: onPanel),
          ),
          const SizedBox(width: 10),
          _Pill(
            width: height,
            color: Palette.player,
            tooltip: s.review,
            onTap: onReview,
            child: const Icon(
              Icons.mic_rounded,
              size: 24,
              color: Palette.onDeep,
            ),
          ),
          const SizedBox(width: 10),
          _Pill(
            width: height,
            color: Palette.player,
            tooltip: s.audioLibrary,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const AudioLibraryPage()),
            ),
            child: const Icon(
              Icons.headphones_rounded,
              size: 24,
              color: Palette.onDeep,
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.color,
    required this.tooltip,
    required this.onTap,
    required this.child,
    this.width,
  });

  final double? width;
  final Color color;
  final String tooltip;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: SizedBox(
      width: width,
      height: RecitationBar.height,
      child: Material(
        color: color,
        elevation: 2,
        shape: const StadiumBorder(side: BorderSide(color: Palette.playerLine)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Center(child: child),
        ),
      ),
    ),
  );
}

/// The place in the whole Mushaf: a tap opens the panel, a drag goes to
/// another page. It fills from the right in every language, as the pages
/// turn.
class _PagePill extends StatefulWidget {
  const _PagePill({
    required this.page,
    required this.onPage,
    required this.onTap,
  });

  final int page;
  final ValueChanged<int> onPage;
  final VoidCallback onTap;

  @override
  State<_PagePill> createState() => _PagePillState();
}

class _PagePillState extends State<_PagePill> {
  /// While dragging, 0–1.
  double? _place;

  static int _pageAt(double place) => 1 + (place * (mushafPages - 1)).round();

  void _step(int by) => widget.onPage((widget.page + by).clamp(1, mushafPages));

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final place = _place ?? (widget.page - 1) / (mushafPages - 1);
    const thumb = 18.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        // What is left beside the paddings, the number and its arrow.
        final track = constraints.maxWidth - 16 - 20 - 32 - 4 - 20 - 8 - thumb;
        return Semantics(
          slider: true,
          label: s.byPage,
          value: '${widget.page}',
          increasedValue: '${(widget.page + 1).clamp(1, mushafPages)}',
          decreasedValue: '${(widget.page - 1).clamp(1, mushafPages)}',
          onIncrease: () => _step(1),
          onDecrease: () => _step(-1),
          child: GestureDetector(
            onHorizontalDragStart: (_) => setState(() => _place = place),
            onHorizontalDragUpdate: (details) => setState(
              () => _place = (_place! - details.delta.dx / track).clamp(0, 1),
            ),
            onHorizontalDragCancel: () => setState(() => _place = null),
            onHorizontalDragEnd: (_) {
              final page = _pageAt(_place!);
              setState(() => _place = null);
              if (page != widget.page) widget.onPage(page);
            },
            child: _Pill(
              color: Palette.player,
              tooltip: s.player,
              onTap: widget.onTap,
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 16, end: 20),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 32,
                        child: Text(
                          '${_pageAt(place)}',
                          textAlign: TextAlign.end,
                          textScaler: TextScaler.noScaling,
                          style: rubik(15, weight: 600, color: Palette.onDeep),
                        ),
                      ),
                      const SizedBox(width: 4),
                      // Tells that a tap opens the panel.
                      const Icon(
                        Icons.keyboard_arrow_up_rounded,
                        size: 20,
                        color: Palette.onDeep,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              height: 6,
                              decoration: BoxDecoration(
                                color: const Color(0x4D000000),
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                            Align(
                              alignment: AlignmentDirectional(place * 2 - 1, 0),
                              child: Container(
                                width: thumb,
                                height: thumb,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Palette.goldOnDeep,
                                    width: 3,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Five bars that move with the sound's own time, so they stand still while
/// it waits for the network.
class _Wave extends StatelessWidget {
  const _Wave();

  static const _heights = [8.6, 15.4, 22.3, 15.4, 8.6];

  @override
  Widget build(BuildContext context) {
    final beat = context.select<RecitationCubit, int>(
      (cubit) => cubit.state.position.inMilliseconds ~/ 250,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 5; i++) ...[
          if (i > 0) const SizedBox(width: 1.7),
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: 3.4,
            height: _heights[(i + beat) % 5],
            decoration: BoxDecoration(
              color: Palette.goldOnDeep,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ],
    );
  }
}
