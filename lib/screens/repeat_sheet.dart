import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../audio/recitation_cubit.dart';
import '../audio/recitation_plan.dart';
import '../mushaf/mushaf_index.dart';
import '../widgets/app_sheet.dart';
import '../widgets/controls.dart';
import 'jump_sheet.dart';

/// "إعدادات التكرار". The first range offered goes from [current], the page's
/// first ayah, to the end of its surah.
Future<void> showRepeatSheet(
  BuildContext context, {
  required MushafIndex index,
  required AyahRef current,
}) => showAppSheet<void>(
  context,
  title: S.of(context).repeat,
  overMushaf: true,
  builder: (_) => _Repeat(index: index, current: current),
);

class _Repeat extends StatefulWidget {
  const _Repeat({required this.index, required this.current});

  final MushafIndex index;
  final AyahRef current;

  @override
  State<_Repeat> createState() => _RepeatState();
}

class _RepeatState extends State<_Repeat> {
  late final RepeatSettings _saved = context
      .read<RecitationCubit>()
      .state
      .repeat;
  late bool _range = _saved.hasRange;
  late AyahRef _from = _saved.from ?? widget.current;
  late AyahRef _to =
      _saved.to ??
      AyahRef(
        widget.current.surah,
        widget.index.surah(widget.current.surah)?.ayahs.length ?? 1,
      );
  late bool _repeatRange = _saved.repeatRange;
  late int _rangeTimes = _saved.rangeTimes;
  late bool _repeatAyah = _saved.repeatAyah;
  late int _ayahTimes = _saved.ayahTimes;
  late bool _goOn = _saved.goOn;
  bool _invalid = false;

  Future<void> _pick({required bool start}) async {
    final s = S.of(context);
    final ayah = await showAyahPicker(
      context,
      title: start ? s.rangeStart : s.rangeEnd,
      initial: start ? _from : _to,
      action: s.done,
    );
    if (ayah == null || !mounted) return;
    setState(() {
      start ? _from = ayah : _to = ayah;
      _invalid = false;
    });
  }

  void _apply() {
    final applied = context.read<RecitationCubit>().applyRepeat(
      widget.index,
      RepeatSettings(
        from: _range ? _from : null,
        to: _range ? _to : null,
        repeatRange: _repeatRange,
        rangeTimes: _rangeTimes,
        repeatAyah: _repeatAyah,
        ayahTimes: _ayahTimes,
        goOn: _goOn,
      ),
    );
    if (applied) {
      Navigator.of(context).pop();
    } else {
      setState(() => _invalid = true);
    }
  }

  String _place(AyahRef ayah) {
    final s = S.of(context);
    final surah = widget.index.surah(ayah.surah);
    return s.place(s.name(surah?.nameAr ?? '', surah?.nameEn ?? ''), ayah.ayah);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final arrow = Icon(Icons.chevron_right_rounded, color: c.textFaint);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RowsCard(
                  children: [
                    SettingRow.toggle(
                      title: s.range,
                      value: _range,
                      onChanged: (on) => setState(() {
                        _range = on;
                        _invalid = false;
                      }),
                    ),
                    if (_range) ...[
                      SettingRow(
                        title: s.from,
                        hint: _place(_from),
                        trailing: arrow,
                        onTap: () => _pick(start: true),
                      ),
                      SettingRow(
                        title: s.to,
                        hint: _place(_to),
                        trailing: arrow,
                        onTap: () => _pick(start: false),
                      ),
                    ],
                  ],
                ),
                if (_invalid)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        s.rangeInvalid,
                        style: rubik(13, color: c.danger),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                RowsCard(
                  children: [
                    SettingRow.toggle(
                      title: s.repeatRange,
                      hint: _range ? null : s.repeatRangeHint,
                      value: _repeatRange,
                      onChanged: (on) => setState(() => _repeatRange = on),
                    ),
                    if (_repeatRange)
                      _Times(
                        times: _rangeTimes,
                        onChanged: (n) => setState(() => _rangeTimes = n),
                      ),
                    SettingRow.toggle(
                      title: s.repeatAyah,
                      hint: s.repeatAyahHint,
                      value: _repeatAyah,
                      onChanged: (on) => setState(() => _repeatAyah = on),
                    ),
                    if (_repeatAyah)
                      _Times(
                        times: _ayahTimes,
                        onChanged: (n) => setState(() => _ayahTimes = n),
                      ),
                    if (!_range && !_repeatRange)
                      SettingRow.toggle(
                        title: s.goOn,
                        value: _goOn,
                        onChanged: (on) => setState(() => _goOn = on),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        FilledButton(onPressed: _apply, child: Text(s.apply)),
      ],
    );
  }
}

class _Times extends StatelessWidget {
  const _Times({required this.times, required this.onChanged});

  final int times;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    Widget button(String label, IconData icon, int next) => IconButton(
      tooltip: label,
      style: IconButton.styleFrom(backgroundColor: c.primarySoft),
      onPressed: next < fewestTimes || next > mostTimes
          ? null
          : () => onChanged(next),
      icon: Icon(icon),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          button(s.fewer, Icons.remove_rounded, times - 1),
          SizedBox(
            width: 64,
            child: Text(
              '$times×',
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.center,
              style: rubik(18, weight: 600, color: c.text),
            ),
          ),
          button(s.more, Icons.add_rounded, times + 1),
        ],
      ),
    );
  }
}
