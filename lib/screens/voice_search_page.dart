import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../audio/recitation_cubit.dart';
import '../library/stories.dart';
import '../mushaf/mushaf_cubit.dart';
import '../mushaf/mushaf_search.dart';
import '../mushaf/mushaf_settings_cubit.dart';
import '../voice/phoneme_index.dart';
import '../voice/voice_ear.dart';
import '../voice/voice_model_cubit.dart';
import '../widgets/keep_awake.dart';
import '../widgets/status_views.dart';
import '../widgets/story_body.dart';
import 'search_page.dart';

/// Recite, and it closes with the [SearchHit] of the place: by itself when
/// there is one, or the one that is chosen.
class VoiceSearchPage extends StatelessWidget {
  const VoiceSearchPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final understood = context.select<MushafSettingsCubit, bool>(
      (c) => c.state.riwaya.understandsVoice,
    );
    return Scaffold(
      appBar: AppBar(title: Text(s.voiceSearch)),
      body: SafeArea(
        child: !understood
            ? EmptyState(
                icon: Icons.mic_off_rounded,
                title: s.soon,
                hint: s.voiceSoon,
              )
            : VoiceSetup(builder: _Listening.new),
      ),
    );
  }
}

/// The notice and the download, and then what needs them. After a download
/// the reader says when, as they may be in the middle of its story.
class VoiceSetup extends StatefulWidget {
  const VoiceSetup({required this.builder, super.key});

  final Widget Function(VoiceModelFiles files) builder;

  @override
  State<VoiceSetup> createState() => _VoiceSetupState();
}

class _VoiceSetupState extends State<VoiceSetup> {
  late bool _waited =
      context.read<VoiceModelCubit>().state.status is VoiceModelDownloading;

  void _start() {
    StoryTurn(context.read()).next();
    setState(() => _waited = false);
  }

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<VoiceModelCubit, VoiceModelState>(
        listenWhen: (_, model) => model.status is! VoiceModelReady,
        listener: (_, model) =>
            setState(() => _waited = model.status is VoiceModelDownloading),
        builder: (context, model) => switch (model.status) {
          _ when !model.noticeSeen => const _FirstNotice(),
          VoiceModelReady(:final files) when !_waited => widget.builder(files),
          VoiceModelReady() => _Waiting(progress: 1, onStart: _start),
          VoiceModelDownloading(:final progress) => _Waiting(
            progress: progress,
          ),
          VoiceModelMissing(:final failed) => _Download(failed: failed),
        },
      );
}

/// A story, over how far the download is.
class _Waiting extends StatelessWidget {
  const _Waiting({required this.progress, this.onStart});

  final double progress;

  /// Null until the files are here.
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    return KeepAwake(
      on: onStart == null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Expanded(child: StoryCard()),
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              borderRadius: BorderRadius.circular(3),
            ),
            const SizedBox(height: 10),
            Text(
              onStart == null
                  ? '${s.voiceDownloading} · ${(progress * 100).floor()}%'
                  : s.downloadDone,
              textAlign: TextAlign.center,
              style: rubik(15, weight: 500, color: c.text),
            ),
            const SizedBox(height: 12),
            if (onStart case final start?)
              FilledButton(onPressed: start, child: Text(s.start))
            else
              OutlinedButton(
                onPressed: context.read<VoiceModelCubit>().cancel,
                child: Text(s.cancel),
              ),
          ],
        ),
      ),
    );
  }
}

/// Gets the voice model ready for the review, and closes with its files.
class VoiceSetupPage extends StatelessWidget {
  const VoiceSetupPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(S.of(context).review)),
    body: SafeArea(child: VoiceSetup(builder: _Ready.new)),
  );
}

class _Ready extends StatefulWidget {
  const _Ready(this.files);

  final VoiceModelFiles files;

  @override
  State<_Ready> createState() => _ReadyState();
}

class _ReadyState extends State<_Ready> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop(widget.files);
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// That the model may be wrong and is no teacher, as its licence asks.
class VoiceNotice extends StatelessWidget {
  const VoiceNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          S.voiceNoticeAr,
          textDirection: TextDirection.rtl,
          style: rubik(16, color: c.text).copyWith(height: 1.8),
        ),
        if (!S.of(context).isArabic) ...[
          const SizedBox(height: 16),
          Text(
            S.voiceNoticeEn,
            style: rubik(15, color: c.text).copyWith(height: 1.5),
          ),
        ],
      ],
    );
  }
}

class _FirstNotice extends StatelessWidget {
  const _FirstNotice();

  @override
  Widget build(BuildContext context) => _Panel(
    icon: Icons.info_outline_rounded,
    action: FilledButton(
      onPressed: context.read<VoiceModelCubit>().acceptNotice,
      child: Text(S.of(context).understood),
    ),
    child: const VoiceNotice(),
  );
}

class _Download extends StatelessWidget {
  const _Download({required this.failed});

  final bool failed;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final cubit = context.read<VoiceModelCubit>();
    final megabytes = (cubit.bytes / 1000000).round();
    return _Panel(
      icon: Icons.download_rounded,
      action: FilledButton(
        onPressed: cubit.download,
        child: Text(failed ? s.retry : s.download),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            s.voiceDownload,
            textAlign: TextAlign.center,
            style: rubik(18, weight: 600, color: c.text),
          ),
          const SizedBox(height: 8),
          Text(
            failed ? s.voiceDownloadFailed : s.voiceDownloadHint(megabytes),
            textAlign: TextAlign.center,
            style: rubik(14, color: failed ? c.danger : c.textSoft),
          ),
        ],
      ),
    );
  }
}

/// An icon, what it says, and a button at the bottom.
class _Panel extends StatelessWidget {
  const _Panel({required this.icon, required this.child, required this.action});

  final IconData icon;
  final Widget child;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    Icon(icon, size: 44, color: c.primary),
                    const SizedBox(height: 20),
                    child,
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          action,
        ],
      ),
    );
  }
}

class _Listening extends StatefulWidget {
  const _Listening(this.files);

  final VoiceModelFiles files;

  @override
  State<_Listening> createState() => _ListeningState();
}

enum _Stage { opening, listening, finishing, over }

class _ListeningState extends State<_Listening> with WidgetsBindingObserver {
  /// Long enough for any search, and the microphone is not left open.
  static const _longest = Duration(seconds: 60);

  late final VoiceEar _ear = context.read();
  StreamSubscription<VoiceEvent>? _events;
  Timer? _limit;
  _Stage _stage = _Stage.opening;
  VoiceProblem? _problem;
  VoiceMatches _matches = const VoiceMatches([]);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Or the microphone hears the reciter that is playing.
    context.read<RecitationCubit>().pause();
    _start();
  }

  void _start() {
    _stage = _Stage.opening;
    _problem = null;
    _matches = const VoiceMatches([]);
    _events = _ear.listen(widget.files).listen(_onEvent);
  }

  void _onEvent(VoiceEvent event) {
    switch (event) {
      case VoiceListening():
        _limit = Timer(_longest, _finish);
        setState(() => _stage = _Stage.listening);
      case VoiceHeard(:final matches, :final last):
        if (matches.sure) {
          if (_hit(matches.all.single) case final hit?) {
            _stop();
            Navigator.of(context).pop(hit);
            return;
          }
        }
        setState(() {
          // What was found stays while the reciter takes a breath or goes back.
          if (matches.all.isNotEmpty) _matches = matches;
          if (last) _end();
        });
      case VoiceFollowed():
        break;
      case VoiceFailed(:final problem):
        if (problem == VoiceProblem.model) {
          _stop();
          unawaited(context.read<VoiceModelCubit>().discard());
          return;
        }
        setState(() {
          _problem = problem;
          _end();
        });
    }
  }

  SearchHit? _hit(VoiceMatch match) {
    final index = context.read<MushafCubit>().state.index;
    final ayah = index?.ayah(match.ayah);
    final surah = index?.surah(match.ayah.surah);
    return ayah == null || surah == null
        ? null
        : SearchHit(surah: surah, page: ayah.page, ayah: ayah);
  }

  void _finish() {
    if (_stage != _Stage.listening) return;
    _limit?.cancel();
    setState(() => _stage = _Stage.finishing);
    unawaited(_ear.finish());
  }

  void _end() {
    _limit?.cancel();
    _stage = _Stage.over;
  }

  void _stop() {
    _end();
    unawaited(_events?.cancel());
    _events = null;
  }

  /// The microphone closes with the screen.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && _stage != _Stage.over) {
      setState(_stop);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final found = [
      for (final m in _matches.all)
        if (_hit(m) case final hit?) (m, hit),
    ];
    final over = _stage == _Stage.over;
    final (title, hint) = switch (_problem) {
      VoiceProblem.notAllowed => (s.voiceNotAllowed, s.voiceNotAllowedHint),
      VoiceProblem() => (s.voiceBusy, s.voiceBusyHint),
      null when _stage == _Stage.opening => (s.voiceOpening, ''),
      null when over => (s.voiceNothing, s.voiceNothingHint),
      null => (s.voiceStart, s.voiceStartHint),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: found.isEmpty
              ? EmptyState(
                  icon: over ? Icons.mic_off_rounded : Icons.mic_rounded,
                  title: title,
                  hint: hint.isEmpty ? null : hint,
                )
              : ListView.separated(
                  padding: const EdgeInsets.only(bottom: 16),
                  itemCount: found.length + 1,
                  separatorBuilder: (_, i) => i == 0
                      ? const SizedBox.shrink()
                      : const Divider(indent: 16, endIndent: 16),
                  itemBuilder: (context, i) {
                    if (i == 0) {
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                        child: Text(
                          found.length == 1
                              ? s.results(1)
                              : over
                              ? s.voiceMany
                              : '${s.voiceMany}. ${s.voiceManyHint}',
                          style: rubik(13, weight: 600, color: c.gold),
                        ),
                      );
                    }
                    final (match, hit) = found[i - 1];
                    return SearchHitRow(
                      hit: hit,
                      isFound: (place, _) =>
                          place + 1 >= match.from && place + 1 <= match.to,
                      onTap: Navigator.of(context).pop,
                    );
                  },
                ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: over
              ? FilledButton.icon(
                  onPressed: () => setState(_start),
                  icon: const Icon(Icons.mic_rounded),
                  label: Text(s.voiceAgain),
                )
              : Column(
                  children: [
                    if (_stage == _Stage.listening)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.fiber_manual_record,
                              size: 12,
                              color: c.danger,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              s.voiceMore,
                              style: rubik(14, color: c.textSoft),
                            ),
                          ],
                        ),
                      ),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _stage == _Stage.listening ? _finish : null,
                        child: Text(s.voiceFinish),
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}
