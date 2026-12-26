import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../audio/recitation_cubit.dart';
import '../audio/recitation_plan.dart';
import '../mushaf/mushaf_index.dart';
import 'audio_library_page.dart';
import 'repeat_sheet.dart';

/// The player, in the place of the bar.
class RecitationPanel extends StatelessWidget {
  const RecitationPanel({
    required this.index,
    required this.page,
    required this.onPlay,
    required this.onClose,
    super.key,
  });

  final MushafIndex index;

  /// The page being read: what would play when nothing is.
  final int page;
  final VoidCallback onPlay;

  /// Folds the panel; the sound goes on.
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final cubit = context.watch<RecitationCubit>();
    final state = cubit.state;
    final step = state.step;
    final ayah = step?.ayah ?? state.repeat.from ?? index.firstAyahOf(page);
    final surah = index.surah(ayah.surah);
    final repeats = state.repeat.repeatAyah || state.repeat.repeatRange;
    return Material(
      color: Palette.player,
      elevation: 6,
      shadowColor: const Color(0x40000000),
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InkWell(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const AudioLibraryPage(),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                s.name(
                                  state.reciter.nameAr,
                                  state.reciter.nameEn,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: rubik(
                                  17,
                                  weight: 600,
                                  color: Palette.onDeep,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.expand_more_rounded,
                              size: 20,
                              color: Palette.onDeep,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          s.place(
                            s.name(surah?.nameAr ?? '', surah?.nameEn ?? ''),
                            ayah.ayah,
                          ),
                          if (step != null && state.repeat.repeatAyah)
                            '${step.ayahTime}/${state.repeat.ayahTimes}',
                        ].join('  ·  '),
                        style: rubik(14, color: const Color(0xE6FFFFFF)),
                      ),
                    ],
                  ),
                ),
                if (step != null)
                  _Small(
                    label: s.stop,
                    icon: Icons.stop_rounded,
                    onTap: cubit.stop,
                  ),
                _Small(
                  label: s.close,
                  icon: Icons.keyboard_arrow_down_rounded,
                  onTap: onClose,
                ),
              ],
            ),
            const SizedBox(height: 8),
            // The controls and the time run from left to right in every
            // language.
            Directionality(
              textDirection: TextDirection.ltr,
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _Speed(speed: state.speed),
                      _Control(
                        label: s.previousAyah,
                        icon: Icons.fast_rewind_rounded,
                        onTap: cubit.hasPreviousAyah
                            ? cubit.previousAyah
                            : null,
                      ),
                      _Play(
                        label: state.playing ? s.pause : s.play,
                        playing: state.playing,
                        loading: state.playing && state.loading,
                        onTap: state.playing ? cubit.pause : onPlay,
                      ),
                      _Control(
                        label: s.nextAyah,
                        icon: Icons.fast_forward_rounded,
                        onTap: cubit.hasNextAyah ? cubit.nextAyah : null,
                      ),
                      _Control(
                        label: s.repeat,
                        icon: Icons.repeat_rounded,
                        color: repeats || state.repeat.hasRange
                            ? Palette.goldOnDeep
                            : null,
                        onTap: () => showRepeatSheet(
                          context,
                          index: index,
                          current: index.firstAyahOf(page),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _Progress(position: state.position, duration: state.duration),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Small extends StatelessWidget {
  const _Small({required this.label, required this.icon, required this.onTap});

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    visualDensity: VisualDensity.compact,
    onPressed: onTap,
    icon: Icon(icon, size: 24, color: Palette.onDeep),
  );
}

class _Control extends StatelessWidget {
  const _Control({
    required this.label,
    required this.icon,
    required this.onTap,
    this.color,
  });

  final String label;
  final IconData icon;
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: onTap,
    icon: Icon(
      icon,
      size: 29,
      color: onTap == null ? const Color(0x66FFFFFF) : color ?? Palette.onDeep,
    ),
  );
}

class _Play extends StatelessWidget {
  const _Play({
    required this.label,
    required this.playing,
    required this.loading,
    required this.onTap,
  });

  final String label;
  final bool playing;
  final bool loading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: onTap,
    style: IconButton.styleFrom(
      backgroundColor: Palette.onDeep,
      fixedSize: const Size.square(54),
    ),
    icon: loading
        ? const SizedBox.square(
            dimension: 24,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: Palette.player,
            ),
          )
        : Icon(
            playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
            size: 32,
            color: Palette.player,
          ),
  );
}

String _speedText(double speed) =>
    speed == speed.roundToDouble() ? '${speed.round()}×' : '$speed×';

class _Speed extends StatelessWidget {
  const _Speed({required this.speed});

  final double speed;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return PopupMenuButton<double>(
      tooltip: S.of(context).speed,
      onSelected: context.read<RecitationCubit>().selectSpeed,
      constraints: const BoxConstraints(minWidth: 120),
      itemBuilder: (_) => [
        for (final value in recitationSpeeds)
          PopupMenuItem(
            value: value,
            height: 42,
            child: Row(
              textDirection: TextDirection.ltr,
              children: [
                SizedBox(
                  width: 26,
                  child: value == speed
                      ? Icon(Icons.check_rounded, size: 18, color: c.primary)
                      : null,
                ),
                Text(
                  _speedText(value),
                  textDirection: TextDirection.ltr,
                  style: rubik(
                    15,
                    weight: value == speed ? 600 : 400,
                    color: value == speed ? c.primary : c.text,
                  ),
                ),
              ],
            ),
          ),
      ],
      child: SizedBox.square(
        dimension: 48,
        child: Center(
          child: Text(
            _speedText(speed),
            textScaler: TextScaler.noScaling,
            style: rubik(16, weight: 600, color: Palette.onDeep),
          ),
        ),
      ),
    );
  }
}

/// The time in the ayah that is playing: each is a file of its own.
class _Progress extends StatelessWidget {
  const _Progress({required this.position, required this.duration});

  final Duration position;
  final Duration? duration;

  static String _time(Duration d) =>
      '${d.inMinutes}:${'${d.inSeconds % 60}'.padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final total = duration ?? Duration.zero;
    final left = total > position ? total - position : Duration.zero;
    final style = rubik(
      12,
      weight: 500,
      color: Palette.onDeep,
    ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    return Row(
      children: [
        Text(_time(position), style: style),
        const SizedBox(width: 10),
        Expanded(
          child: ExcludeSemantics(
            child: LinearProgressIndicator(
              minHeight: 6,
              value: total == Duration.zero
                  ? 0
                  : (position.inMilliseconds / total.inMilliseconds).clamp(
                      0,
                      1,
                    ),
              color: Palette.goldOnDeep,
              backgroundColor: const Color(0x4D000000),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text('-${_time(left)}', style: style),
      ],
    );
  }
}
