import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../mushaf/mushaf_cubit.dart';
import '../mushaf/mushaf_index.dart';
import '../widgets/app_sheet.dart';
import '../widgets/controls.dart';
import '../widgets/wheel_column.dart';

/// An ayah by its surah and number; null when it is closed.
Future<AyahRef?> showAyahPicker(
  BuildContext context, {
  required String title,
  required AyahRef initial,
  required String action,
}) => showAppSheet<AyahRef>(
  context,
  title: title,
  overMushaf: true,
  builder: (context) => _AyahPicker(
    initial: initial,
    action: action,
    onPicked: Navigator.of(context).pop,
  ),
);

/// "انتقال سريع": to a surah and ayah, or to a page. Gives the page.
Future<int?> showJumpSheet(
  BuildContext context, {
  required int page,
  bool overMushaf = false,
}) => showAppSheet<int>(
  context,
  title: S.of(context).jump,
  overMushaf: overMushaf,
  builder: (_) => _Jump(page: page),
);

class _Jump extends StatefulWidget {
  const _Jump({required this.page});

  final int page;

  @override
  State<_Jump> createState() => _JumpState();
}

class _JumpState extends State<_Jump> {
  bool _byPage = false;
  late final _number = TextEditingController();

  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

  int? get _page {
    final page = int.tryParse(_number.text);
    return page != null && page >= 1 && page <= mushafPages ? page : null;
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final index = context.read<MushafCubit>().state.index!;
    final page = _page;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Segments(
          values: const [false, true],
          selected: _byPage,
          label: (byPage) => byPage ? s.byPage : s.byAyah,
          onSelected: (byPage) => setState(() => _byPage = byPage),
        ),
        const SizedBox(height: 14),
        if (_byPage) ...[
          TextField(
            controller: _number,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(3),
            ],
            textAlign: TextAlign.center,
            style: rubik(28, weight: 600, color: context.palette.text),
            decoration: const InputDecoration(hintText: '1 – $mushafPages'),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) {
              if (_page case final page?) Navigator.of(context).pop(page);
            },
          ),
          const SizedBox(height: 10),
          Text(
            page == null
                ? ' '
                : '${s.surahName(s.name(index.surahAt(page).nameAr, index.surahAt(page).nameEn))} · ${s.juz(index.juzAt(page))}',
            textAlign: TextAlign.center,
            style: rubik(14, color: context.palette.textSoft),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: page == null
                ? null
                : () => Navigator.of(context).pop(page),
            child: Text(s.go),
          ),
        ] else
          Flexible(
            child: _AyahPicker(
              initial: index.firstAyahOf(widget.page),
              action: s.go,
              onPicked: (ayah) => Navigator.of(context).pop(index.pageOf(ayah)),
            ),
          ),
      ],
    );
  }
}

class _AyahPicker extends StatefulWidget {
  const _AyahPicker({
    required this.initial,
    required this.action,
    required this.onPicked,
  });

  final AyahRef initial;
  final String action;
  final ValueChanged<AyahRef> onPicked;

  @override
  State<_AyahPicker> createState() => _AyahPickerState();
}

class _AyahPickerState extends State<_AyahPicker> {
  late final _mushaf = context.read<MushafCubit>().state;
  late List<Surah> _found = _mushaf.index!.surahs;
  late Surah _surah =
      _mushaf.index!.surah(widget.initial.surah) ?? _found.first;

  /// From 0.
  late int _ayah = widget.initial.ayah.clamp(1, _surah.ayahs.length) - 1;

  late final _surahs = FixedExtentScrollController(
    initialItem: _found.indexOf(_surah),
  );
  late final _ayahs = FixedExtentScrollController(initialItem: _ayah);

  @override
  void dispose() {
    _surahs.dispose();
    _ayahs.dispose();
    super.dispose();
  }

  void _select(Surah surah) {
    if (surah == _surah) return;
    setState(() {
      _surah = surah;
      _ayah = 0;
    });
    _ayahs.jumpToItem(0);
  }

  void _search(String name) {
    final found = _mushaf.search!.surahs(name);
    setState(() => _found = found);
    if (found.isEmpty) return;
    final surah = found.contains(_surah) ? _surah : found.first;
    _select(surah);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _surahs.hasClients) {
        _surahs.jumpToItem(found.indexOf(surah));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          onChanged: _search,
          decoration: InputDecoration(
            hintText: s.surahSearch,
            prefixIcon: const Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(height: 8),
        Flexible(
          child: SizedBox(
            height: 290,
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: WheelColumn(
                    title: s.surah,
                    empty: s.searchEmpty,
                    controller: _surahs,
                    items: [
                      for (final x in _found)
                        '${x.number}. ${s.name(x.nameAr, x.nameEn)}',
                    ],
                    selected: _found.indexOf(_surah),
                    onSelected: (i) => _select(_found[i]),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: WheelColumn(
                    title: s.ayah,
                    controller: _ayahs,
                    items: [
                      for (var i = 1; i <= _surah.ayahs.length; i++) '$i',
                    ],
                    selected: _ayah,
                    onSelected: (i) => setState(() => _ayah = i),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _found.isEmpty
              ? null
              : () => widget.onPicked(AyahRef(_surah.number, _ayah + 1)),
          child: Text(widget.action),
        ),
      ],
    );
  }
}
