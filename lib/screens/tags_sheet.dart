import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../library/library.dart';
import '../widgets/app_sheet.dart';
import '../widgets/controls.dart';

/// The tags of [bookmark], which is saved if it was not.
Future<void> showTagPicker(
  BuildContext context, {
  required String numbering,
  required Bookmark bookmark,
  bool overMushaf = false,
}) => showAppSheet<void>(
  context,
  title: S.of(context).tags,
  overMushaf: overMushaf,
  builder: (_) => _TagPicker(numbering: numbering, bookmark: bookmark),
);

class _TagPicker extends StatefulWidget {
  const _TagPicker({required this.numbering, required this.bookmark});

  final String numbering;
  final Bookmark bookmark;

  @override
  State<_TagPicker> createState() => _TagPickerState();
}

class _TagPickerState extends State<_TagPicker> {
  late final _chosen = {...widget.bookmark.tags};

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final cubit = context.watch<LibraryCubit>();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: SingleChildScrollView(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tag in cubit.state.tags)
                  PillChip(
                    label: tag.name,
                    selected: _chosen.contains(tag.id),
                    onTap: () => setState(
                      () => _chosen.contains(tag.id)
                          ? _chosen.remove(tag.id)
                          : _chosen.add(tag.id),
                    ),
                  ),
                PillChip(
                  label: s.newTag,
                  selected: false,
                  leading: Icon(Icons.add_rounded, size: 18, color: c.primary),
                  onTap: () async {
                    final name = await askTagName(context);
                    if (name == null || !mounted) return;
                    final tag = cubit.createTag(name);
                    if (tag != null) setState(() => _chosen.add(tag.id));
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () {
            cubit.add(widget.numbering, widget.bookmark.withTags(_chosen));
            Navigator.of(context).pop();
          },
          child: Text(s.save),
        ),
      ],
    );
  }
}

/// Null when it is cancelled.
Future<String?> askTagName(BuildContext context, {String initial = ''}) =>
    showDialog<String>(
      context: context,
      builder: (_) => _TagName(initial: initial),
    );

class _TagName extends StatefulWidget {
  const _TagName({required this.initial});

  final String initial;

  @override
  State<_TagName> createState() => _TagNameState();
}

class _TagNameState extends State<_TagName> {
  late final _name = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return AlertDialog(
      title: Text(widget.initial.isEmpty ? s.newTag : s.rename),
      content: TextField(
        controller: _name,
        autofocus: true,
        maxLength: 40,
        decoration: InputDecoration(hintText: s.tagName),
        onSubmitted: (name) => Navigator.of(context).pop(name),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_name.text),
          child: Text(s.save),
        ),
      ],
    );
  }
}

/// Renames and deletes tags.
Future<void> showTagsManager(BuildContext context) => showAppSheet<void>(
  context,
  title: S.of(context).tags,
  builder: (_) => const _TagsManager(),
);

class _TagsManager extends StatelessWidget {
  const _TagsManager();

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final cubit = context.watch<LibraryCubit>();
    return SingleChildScrollView(
      child: RowsCard(
        children: [
          for (final tag in cubit.state.tags)
            SettingRow(
              title: tag.name,
              icon: Icons.sell_outlined,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: s.rename,
                    icon: Icon(Icons.edit_outlined, color: c.textSoft),
                    onPressed: () async {
                      final name = await askTagName(context, initial: tag.name);
                      if (name != null) cubit.renameTag(tag.id, name);
                    },
                  ),
                  IconButton(
                    tooltip: s.delete,
                    icon: Icon(Icons.delete_outline_rounded, color: c.danger),
                    onPressed: () async {
                      final yes = await confirm(
                        context,
                        title: '${s.delete} "${tag.name}"؟',
                        hint: s.deleteTagHint,
                        action: s.delete,
                      );
                      if (yes) cubit.deleteTag(tag.id);
                    },
                  ),
                ],
              ),
            ),
          SettingRow(
            title: s.newTag,
            icon: Icons.add_rounded,
            onTap: () async {
              final name = await askTagName(context);
              if (name != null) cubit.createTag(name);
            },
          ),
        ],
      ),
    );
  }
}
