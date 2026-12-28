import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../audio/recitation_cubit.dart';
import '../audio/reciters.dart';
import '../audio/reciters_cubit.dart';
import '../mushaf/mushaf_search.dart';
import '../widgets/controls.dart';
import '../widgets/status_views.dart';
import 'downloads_page.dart';

enum _Filter { all, murattal, mujawwad, muallim, warsh }

/// "المكتبة الصوتية": a tap chooses the reciter; the download button opens
/// the surahs.
class AudioLibraryPage extends StatefulWidget {
  const AudioLibraryPage({super.key});

  @override
  State<AudioLibraryPage> createState() => _AudioLibraryPageState();
}

class _AudioLibraryPageState extends State<AudioLibraryPage> {
  var _filter = _Filter.all;
  String _name = '';

  @override
  void initState() {
    super.initState();
    final cubit = context.read<RecitersCubit>();
    if (cubit.state.list.isEmpty) unawaited(cubit.load());
  }

  bool _shown(Reciter r) =>
      switch (_filter) {
        _Filter.all => true,
        _Filter.murattal => r.type == ReadingType.murattal,
        _Filter.mujawwad => r.type == ReadingType.mujawwad,
        _Filter.muallim => r.type == ReadingType.muallim,
        _Filter.warsh => r.warsh,
      } &&
      (simplify(r.nameAr).contains(_name) ||
          r.nameEn.toLowerCase().contains(_name));

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final chosen = context.select<RecitationCubit, Reciter>(
      (cubit) => cubit.state.reciter,
    );
    final reciters = context.watch<RecitersCubit>().state;
    final shown = reciters.list.where(_shown).toList();
    return Scaffold(
      appBar: AppBar(title: Text(s.audioLibrary)),
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: TextField(
                onChanged: (name) => setState(() => _name = simplify(name)),
                decoration: InputDecoration(
                  hintText: s.reciterSearch,
                  prefixIcon: const Icon(Icons.search_rounded),
                ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  for (final filter in _Filter.values) ...[
                    if (filter != _Filter.all) const SizedBox(width: 8),
                    PillChip(
                      label: switch (filter) {
                        _Filter.all => s.all,
                        _Filter.murattal => s.murattal,
                        _Filter.mujawwad => s.mujawwad,
                        _Filter.muallim => s.muallim,
                        _Filter.warsh => s.warsh,
                      },
                      selected: filter == _filter,
                      onTap: () => setState(() => _filter = filter),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: reciters.failed
                  ? LoadFailed(onRetry: context.read<RecitersCubit>().load)
                  : reciters.list.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : shown.isEmpty
                  ? EmptyState(
                      icon: Icons.person_search_rounded,
                      title: s.searchEmpty,
                    )
                  : ListView.separated(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        0,
                        16,
                        16 + MediaQuery.viewPaddingOf(context).bottom,
                      ),
                      itemCount: shown.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) => _ReciterCard(
                        reciter: shown[i],
                        selected: shown[i] == chosen,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReciterCard extends StatelessWidget {
  const _ReciterCard({required this.reciter, required this.selected});

  final Reciter reciter;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final name = s.name(reciter.nameAr, reciter.nameEn);
    return Semantics(
      selected: selected,
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide(
            color: selected ? c.primary : c.line,
            width: selected ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.read<RecitationCubit>().selectReciter(reciter),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 6, 12),
            child: Row(
              children: [
                ReciterAvatar(reciter: reciter, selected: selected),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: rubik(15.5, weight: 600, color: c.text),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        s.kindOf(reciter),
                        style: rubik(13, color: c.textSoft),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  Icon(Icons.check_circle_rounded, size: 26, color: c.primary),
                IconButton(
                  tooltip: s.downloads,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => DownloadsPage(reciter: reciter),
                    ),
                  ),
                  icon: Icon(
                    Icons.download_for_offline_outlined,
                    color: c.textSoft,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ReciterAvatar extends StatelessWidget {
  const ReciterAvatar({
    required this.reciter,
    this.selected = false,
    super.key,
  });

  final Reciter reciter;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final letters = Text(
      reciter.initials(s.name(reciter.nameAr, reciter.nameEn)),
      textScaler: TextScaler.noScaling,
      style: rubik(
        16,
        weight: 600,
        height: 1.2,
        color: selected ? c.surface : c.primary,
      ),
    );
    return ExcludeSemantics(
      child: Container(
        width: 50,
        height: 50,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? c.primary : c.primarySoft,
        ),
        foregroundDecoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: selected ? c.primary : c.primaryLine),
        ),
        clipBehavior: Clip.antiAlias,
        child: switch (reciter.image) {
          final image? => CachedNetworkImage(
            imageUrl: image,
            width: 50,
            height: 50,
            memCacheWidth: 200,
            fit: BoxFit.cover,
            placeholder: (_, _) => Center(child: letters),
            errorWidget: (_, _, _) => Center(child: letters),
          ),
          null => letters,
        },
      ),
    );
  }
}
