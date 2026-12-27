import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../library/library.dart';
import '../mushaf/mushaf_index.dart';
import '../mushaf/mushaf_settings_cubit.dart';
import '../widgets/ayah_text.dart';
import '../widgets/controls.dart';
import '../widgets/status_views.dart';
import 'reader_page.dart';
import 'tags_sheet.dart';

class BookmarksTab extends StatelessWidget {
  const BookmarksTab({required this.index, super.key});

  final MushafIndex index;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final numbering = context.select<MushafSettingsCubit, String>(
      (cubit) => cubit.state.riwaya.numbering,
    );
    final library = context.watch<LibraryCubit>().state;
    final shelf = library.shelf(numbering);
    if (shelf.recents.isEmpty && shelf.bookmarks.isEmpty) {
      return EmptyState(
        icon: Icons.bookmark_border_rounded,
        title: s.noBookmarks,
        hint: s.noBookmarksHint,
      );
    }
    Widget row(Bookmark b) => _BookmarkRow(
      key: ValueKey((b.page, b.ayah)),
      index: index,
      numbering: numbering,
      bookmark: b,
      tags: library.tags,
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        if (shelf.recents.isNotEmpty) ...[
          SectionTitle(s.recentPages),
          SizedBox(
            height: 76,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: shelf.recents.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, i) =>
                  _Recent(index: index, page: shelf.recents[i]),
            ),
          ),
        ],
        SectionTitle(
          s.bookmarks,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: s.tags,
                onPressed: () => showTagsManager(context),
                icon: Icon(Icons.sell_outlined, size: 20, color: c.primary),
              ),
              PopupMenuButton<BookmarkSort>(
                tooltip: s.sort,
                icon: Icon(Icons.sort_rounded, size: 22, color: c.primary),
                initialValue: library.sort,
                onSelected: context.read<LibraryCubit>().sortBy,
                itemBuilder: (_) => [
                  for (final (sort, label) in [
                    (BookmarkSort.date, s.sortDate),
                    (BookmarkSort.place, s.sortPlace),
                    (BookmarkSort.tag, s.sortTag),
                  ])
                    PopupMenuItem(value: sort, child: Text(label)),
                ],
              ),
            ],
          ),
        ),
        if (shelf.bookmarks.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: EmptyState(
              icon: Icons.bookmark_border_rounded,
              title: s.noBookmarks,
              hint: s.noBookmarksHint,
            ),
          )
        else
          for (final (title, bookmarks) in _groups(s, library, shelf)) ...[
            if (title.isNotEmpty) SectionTitle(title),
            RowsCard(children: [for (final b in bookmarks) row(b)]),
          ],
      ],
    );
  }

  /// The groups that are not empty, each with its title.
  List<(String, List<Bookmark>)> _groups(S s, Library library, Shelf shelf) {
    final sorted = [...shelf.bookmarks];
    if (library.sort == BookmarkSort.place) {
      sorted.sort(
        (a, b) => a.page != b.page
            ? a.page.compareTo(b.page)
            : (a.ayah ?? const AyahRef(0, 0)).compareTo(
                b.ayah ?? const AyahRef(0, 0),
              ),
      );
    } else {
      sorted.sort((a, b) => b.date.compareTo(a.date));
    }
    final groups = library.sort == BookmarkSort.tag
        ? [
            for (final t in library.tags)
              (t.name, [...sorted.where((b) => b.tags.contains(t.id))]),
            (s.noTag, [...sorted.where((b) => b.tags.isEmpty)]),
          ]
        : [
            (s.pageBookmarks, [...sorted.where((b) => b.ayah == null)]),
            (s.ayahBookmarks, [...sorted.where((b) => b.ayah != null)]),
          ];
    return [
      for (final g in groups)
        if (g.$2.isNotEmpty) g,
    ];
  }
}

class _Recent extends StatelessWidget {
  const _Recent({required this.index, required this.page});

  final MushafIndex index;
  final int page;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final surah = index.surahAt(page);
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: c.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openReader(context, page),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.name(surah.nameAr, surah.nameEn),
                style: rubik(15, weight: 600, color: c.text),
              ),
              Text(s.page(page), style: rubik(13, color: c.textSoft)),
            ],
          ),
        ),
      ),
    );
  }
}

class _BookmarkRow extends StatelessWidget {
  const _BookmarkRow({
    required this.index,
    required this.numbering,
    required this.bookmark,
    required this.tags,
    super.key,
  });

  final MushafIndex index;
  final String numbering;
  final Bookmark bookmark;
  final List<Tag> tags;

  void _remove(BuildContext context) {
    final s = S.of(context);
    final cubit = context.read<LibraryCubit>()..remove(numbering, bookmark);
    showMessage(
      context,
      s.bookmarkRemoved,
      action: SnackBarAction(
        label: s.undo,
        onPressed: () => cubit.add(numbering, bookmark),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final ayah = bookmark.ayah;
    final surah = ayah == null
        ? index.surahAt(bookmark.page)
        : index.surah(ayah.surah) ?? index.surahAt(bookmark.page);
    final name = s.name(surah.nameAr, surah.nameEn);
    final text = ayah == null ? null : index.ayah(ayah)?.text;
    final own = tags.where((t) => bookmark.tags.contains(t.id));
    return InkWell(
      onTap: () => openReader(context, bookmark.page, ayah: ayah),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 4, 10),
        child: Row(
          children: [
            Icon(
              ayah == null ? Icons.bookmark_rounded : Icons.star_rounded,
              color: ayah == null ? c.primary : c.gold,
              size: 24,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (text != null)
                    Text(
                      text,
                      textDirection: TextDirection.rtl,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: riwayaText(context, 18, c.text),
                    ),
                  Text(
                    ayah == null ? s.surahName(name) : s.place(name, ayah.ayah),
                    style: ayah == null
                        ? rubik(15, weight: 600, color: c.text)
                        : rubik(13, color: c.textSoft),
                  ),
                  if (ayah == null)
                    Text(
                      '${s.page(bookmark.page)} · ${s.juz(index.juzAt(bookmark.page))}',
                      style: rubik(13, color: c.textSoft),
                    ),
                  if (own.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [for (final t in own) SoonBadge(t.name)],
                    ),
                  ],
                ],
              ),
            ),
            PopupMenuButton<VoidCallback>(
              tooltip: s.moreOptions,
              icon: Icon(Icons.more_vert_rounded, color: c.textFaint),
              onSelected: (action) => action(),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: () => showTagPicker(
                    context,
                    numbering: numbering,
                    bookmark: bookmark,
                  ),
                  child: Text(s.tags),
                ),
                PopupMenuItem(
                  value: () => _remove(context),
                  child: Text(s.delete),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
