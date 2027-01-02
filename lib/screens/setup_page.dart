import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../library/stories.dart';
import '../mushaf/mushaf_cubit.dart';
import '../widgets/keep_awake.dart';
import '../widgets/status_views.dart';
import '../widgets/story_body.dart';

/// Shows [child] when the Mushaf is ready. After a download the reader says
/// when, as they may be in the middle of its story.
class SetupGate extends StatefulWidget {
  const SetupGate({required this.child, super.key});

  final Widget child;

  @override
  State<SetupGate> createState() => _SetupGateState();
}

class _SetupGateState extends State<SetupGate> {
  late bool _waited = context.read<MushafCubit>().state.preparing;

  void _start() {
    StoryTurn(context.read()).next();
    setState(() => _waited = false);
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<MushafCubit, MushafState>(
    listenWhen: (_, state) => state.preparing && !_waited,
    listener: (_, _) => setState(() => _waited = true),
    buildWhen: (a, b) => a.index != b.index,
    builder: (context, state) => state.index == null || _waited
        ? SetupPage(onStart: _start)
        : widget.child,
  );
}

/// The first run: the Mushaf's files are on their way.
class SetupPage extends StatelessWidget {
  const SetupPage({required this.onStart, super.key});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<MushafCubit>();
    final state = cubit.state;
    final ready = state.index != null;
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Palette.light.primaryDeep,
        body: KeepAwake(
          on: state.preparing,
          child: SafeArea(
            child: state.failed
                ? LoadFailed(onRetry: cubit.retry, color: Palette.onDeep)
                : state.preparing || ready
                ? _Waiting(state, onStart: ready ? onStart : null)
                : const _Logo(),
          ),
        ),
      ),
    );
  }
}

/// A usual start, for a moment.
class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset('assets/logo.png', height: 128),
        const SizedBox(height: 24),
        Text(
          S.of(context).appName,
          style: rubik(26, weight: 700, color: Palette.onDeep),
        ),
      ],
    ),
  );
}

/// A story, over how far the download is.
class _Waiting extends StatelessWidget {
  const _Waiting(this.state, {required this.onStart});

  final MushafState state;

  /// Null until the Mushaf is ready.
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final progress = state.progress;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 10,
            children: [
              Image.asset('assets/logo.png', height: 40),
              Flexible(
                child: Text(
                  s.appName,
                  style: rubik(19, weight: 700, color: Palette.onDeep),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Expanded(child: StoryCard()),
          const SizedBox(height: 16),
          if (onStart case final start?) ...[
            Text(
              s.mushafReady,
              textAlign: TextAlign.center,
              style: rubik(15, weight: 500, color: Palette.onDeep),
            ),
            const SizedBox(height: 10),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Palette.goldOnDeep,
                foregroundColor: Palette.light.primaryDeep,
              ),
              onPressed: start,
              child: Text(s.start),
            ),
          ] else ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                color: Palette.goldOnDeep,
                backgroundColor: const Color(0x26FFFFFF),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              progress == null
                  ? s.preparing
                  : '${s.preparing} · ${(progress * 100).round()}%',
              textAlign: TextAlign.center,
              style: rubik(15, weight: 500, color: Palette.onDeep),
            ),
            const SizedBox(height: 4),
            Text(
              s.preparingHint,
              textAlign: TextAlign.center,
              style: rubik(13, color: const Color(0xB3FFFFFF)),
            ),
          ],
        ],
      ),
    );
  }
}
