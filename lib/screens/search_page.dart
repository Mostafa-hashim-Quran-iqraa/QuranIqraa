import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../mushaf/mushaf_cubit.dart';
import '../mushaf/mushaf_search.dart';
import '../widgets/controls.dart';
import '../widgets/status_views.dart';
import 'reader_page.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({this.onPicked, super.key});

  /// From inside the Mushaf: turns to the page instead of opening it anew.
  final ValueChanged<SearchHit>? onPicked;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _text = TextEditingController();
  Timer? _wait;
  String _query = '';
  List<SearchHit> _hits = const [];

  @override
  void dispose() {
    _wait?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _changed(String text) {
    _wait?.cancel();
    _wait = Timer(const Duration(milliseconds: 250), () {
      setState(() {
        _query = text.trim();
        _hits = context.read<MushafCubit>().state.search?.find(text) ?? [];
      });
    });
  }

  void _open(SearchHit hit) {
    if (widget.onPicked case final onPicked?) {
      Navigator.of(context).pop();
      onPicked(hit);
    } else {
      openReader(context, hit.page, ayah: hit.ayah?.ref);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsetsDirectional.only(end: 16),
          child: TextField(
            controller: _text,
            autofocus: true,
            onChanged: _changed,
            textInputAction: TextInputAction.search,
            style: rubik(15, color: c.text),
            decoration: InputDecoration(
              hintText: s.searchHint,
              suffixIcon: _text.text.isEmpty && _query.isEmpty
                  ? const Icon(Icons.search_rounded)
                  : IconButton(
                      tooltip: s.delete,
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _text.clear();
                        _changed('');
                      },
                    ),
            ),
          ),
        ),
      ),
      body: _query.isEmpty
          ? EmptyState(icon: Icons.search_rounded, title: s.searchStart)
          : _hits.isEmpty
          ? EmptyState(icon: Icons.search_off_rounded, title: s.searchEmpty)
          : ListView.separated(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.only(bottom: 24),
              itemCount: _hits.length + 1,
              separatorBuilder: (_, i) => i == 0
                  ? const SizedBox.shrink()
                  : const Divider(indent: 16, endIndent: 16),
              itemBuilder: (context, i) => i == 0
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                      child: Text(
                        s.results(_hits.length),
                        style: rubik(13, weight: 600, color: c.gold),
                      ),
                    )
                  : _Hit(hit: _hits[i - 1], query: _query, onTap: _open),
            ),
    );
  }
}

class _Hit extends StatelessWidget {
  const _Hit({required this.hit, required this.query, required this.onTap});

  final SearchHit hit;
  final String query;
  final ValueChanged<SearchHit> onTap;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final surah = s.name(hit.surah.nameAr, hit.surah.nameEn);
    final ayah = hit.ayah;
    return InkWell(
      onTap: () => onTap(hit),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: ayah == null
            ? Row(
                children: [
                  StarNumber(hit.surah.number),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      s.surahName(surah),
                      style: rubik(16, weight: 600, color: c.text),
                    ),
                  ),
                  Text(s.page(hit.page), style: rubik(13, color: c.textFaint)),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text.rich(
                    TextSpan(children: _marked(ayah.text, c)),
                    textDirection: TextDirection.rtl,
                    style: ayahText(20, c.text),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${s.place(surah, ayah.ref.ayah)} · ${s.page(hit.page)}',
                    style: rubik(13, color: c.textSoft),
                  ),
                ],
              ),
      ),
    );
  }

  /// The words of the query, in green. Whole words, so the letters keep
  /// joining.
  List<InlineSpan> _marked(String text, Palette c) {
    final words = simplify(query).split(' ').where((w) => w.length > 1);
    return [
      for (final word in text.split(' '))
        TextSpan(
          text: '$word ',
          style: words.any(simplify(word).contains)
              ? TextStyle(color: c.primary, backgroundColor: c.primarySoft)
              : null,
        ),
    ];
  }
}
