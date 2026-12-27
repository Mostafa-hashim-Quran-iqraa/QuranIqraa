import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../mushaf/mushaf_cubit.dart';
import '../widgets/keep_awake.dart';
import '../widgets/status_views.dart';

/// The first run: the Mushaf's files are on their way.
class SetupPage extends StatelessWidget {
  const SetupPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final cubit = context.watch<MushafCubit>();
    final state = cubit.state;
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Palette.light.primaryDeep,
        body: KeepAwake(
          on: state.preparing,
          child: SafeArea(
            child: state.failed
                ? LoadFailed(onRetry: cubit.retry, color: Palette.onDeep)
                : Center(
                    child: Padding(
                      padding: const EdgeInsets.all(40),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset('assets/logo.png', height: 128),
                          const SizedBox(height: 24),
                          Text(
                            s.appName,
                            style: rubik(
                              26,
                              weight: 700,
                              color: Palette.onDeep,
                            ),
                          ),
                          // Its place is kept, so the logo does not move.
                          Visibility(
                            visible: state.preparing,
                            maintainSize: true,
                            maintainAnimation: true,
                            maintainState: true,
                            child: Column(
                              children: [
                                const SizedBox(height: 36),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: LinearProgressIndicator(
                                    value: state.progress,
                                    minHeight: 6,
                                    color: Palette.goldOnDeep,
                                    backgroundColor: const Color(0x26FFFFFF),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  state.progress == null
                                      ? s.preparing
                                      : '${s.preparing} · ${(state.progress! * 100).round()}%',
                                  style: rubik(
                                    15,
                                    weight: 500,
                                    color: Palette.onDeep,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  s.preparingHint,
                                  textAlign: TextAlign.center,
                                  style: rubik(
                                    13,
                                    color: const Color(0xB3FFFFFF),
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
      ),
    );
  }
}
