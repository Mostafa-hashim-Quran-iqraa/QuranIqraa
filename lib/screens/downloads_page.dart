import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../audio/downloads_cubit.dart';
import '../audio/recitation_cubit.dart';
import '../audio/reciters.dart';
import '../mushaf/mushaf_cubit.dart';
import '../mushaf/mushaf_index.dart';
import '../mushaf/mushaf_settings_cubit.dart';
import '../widgets/controls.dart';

/// The surahs of one reciter: listen to one, or keep it on the phone.
class DownloadsPage extends StatefulWidget {
  const DownloadsPage({required this.reciter, super.key});

  final Reciter reciter;

  @override
  State<DownloadsPage> createState() => _DownloadsPageState();
}

class _DownloadsPageState extends State<DownloadsPage> {
  late final MushafIndex _index = context.read<MushafCubit>().state.index!;

  @override
  void initState() {
    super.initState();
    context.read<DownloadsCubit>().look(widget.reciter, _index);
  }

  void _listen(Surah surah) {
    if (!context.read<MushafSettingsCubit>().state.riwaya.playsRecitations) {
      showMessage(context, S.of(context).noAudioForRiwaya);
      return;
    }
    context.read<RecitationCubit>()
      ..selectReciter(widget.reciter)
      ..playFrom(_index, AyahRef(surah.number, 1));
  }

  Future<void> _delete(Surah surah) async {
    final s = S.of(context);
    final cubit = context.read<DownloadsCubit>();
    final yes = await confirm(
      context,
      title: s.deleteDownload(s.name(surah.nameAr, surah.nameEn)),
      action: s.delete,
    );
    if (yes) await cubit.delete(widget.reciter, surah);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final cubit = context.watch<DownloadsCubit>();
    final reciter = widget.reciter;
    final playing = context.select<RecitationCubit, int?>(
      (cubit) => cubit.state.playing && cubit.state.reciter == reciter
          ? cubit.state.step?.ayah.surah
          : null,
    );
    return BlocListener<DownloadsCubit, DownloadsState>(
      listenWhen: (a, b) => a.failed != b.failed && b.failed?.key.$1 == reciter,
      listener: (context, _) => showMessage(context, s.downloadFailed),
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            children: [
              Text(s.name(reciter.nameAr, reciter.nameEn)),
              Text(s.kindOf(reciter), style: rubik(12.5, color: c.textSoft)),
            ],
          ),
        ),
        body: ListView.builder(
          padding: EdgeInsets.only(
            bottom: 16 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          itemCount: _index.surahs.length,
          itemBuilder: (context, i) {
            final surah = _index.surahs[i];
            final key = (reciter, surah.number);
            final part = cubit.state.running[key];
            final done = cubit.state.done.contains(key);
            final here = playing == surah.number;
            return Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 8, 6),
              child: Row(
                children: [
                  StarNumber(surah.number),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.name(surah.nameAr, surah.nameEn),
                          style: rubik(16, weight: 600, color: c.text),
                        ),
                        Text(
                          done ? s.downloaded : s.ayahCount(surah.ayahs.length),
                          style: rubik(
                            13,
                            color: done ? c.primary : c.textSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: here ? s.pause : s.listen,
                    onPressed: here
                        ? context.read<RecitationCubit>().pause
                        : () => _listen(surah),
                    icon: Icon(
                      here
                          ? Icons.pause_circle_rounded
                          : Icons.play_circle_outline_rounded,
                      color: c.primary,
                      size: 28,
                    ),
                  ),
                  if (part != null)
                    IconButton(
                      tooltip: s.cancel,
                      onPressed: () => cubit.cancel(reciter, surah.number),
                      icon: SizedBox.square(
                        dimension: 26,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            CircularProgressIndicator(
                              value: part == 0 ? null : part,
                              strokeWidth: 2.5,
                            ),
                            Icon(
                              Icons.close_rounded,
                              size: 14,
                              color: c.textSoft,
                            ),
                          ],
                        ),
                      ),
                    )
                  else if (done)
                    IconButton(
                      tooltip: s.delete,
                      onPressed: () => _delete(surah),
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: c.textFaint,
                      ),
                    )
                  else
                    IconButton(
                      tooltip: s.download,
                      onPressed: () => cubit.download(reciter, surah),
                      icon: Icon(Icons.download_rounded, color: c.textSoft),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
