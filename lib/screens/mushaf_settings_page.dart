import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../mushaf/mushaf_index.dart';
import '../mushaf/mushaf_settings.dart';
import '../mushaf/mushaf_settings_cubit.dart';
import '../mushaf/riwaya.dart';
import '../sdk/mushaf_sdk.dart';
import '../widgets/controls.dart';
import 'color_picker_sheet.dart';
import 'display_sheet.dart';

/// "إعدادات المصحف". A real page above shows every choice at once; nothing
/// changes in the Mushaf until "تطبيق".
class MushafSettingsPage extends StatefulWidget {
  const MushafSettingsPage({this.page, super.key});

  /// The page being read. Without one, a page with a surah's start.
  final int? page;

  @override
  State<MushafSettingsPage> createState() => _MushafSettingsPageState();
}

class _MushafSettingsPageState extends State<MushafSettingsPage> {
  late final MushafSettingsCubit _cubit = context.read();
  late MushafSettings _draft = _cubit.state;

  bool get _changed => _draft != _cubit.state;

  void _change(MushafSettings settings) => setState(() => _draft = settings);

  void _apply() {
    _cubit.apply(_draft);
    showMessage(context, S.of(context).applied);
    Navigator.of(context).pop();
  }

  Future<void> _leave() async {
    final s = S.of(context);
    final apply = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.unsavedTitle),
        content: Text(s.unsavedHint),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(s.discard),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(s.apply),
          ),
        ],
      ),
    );
    if (apply == null || !mounted) return;
    if (apply) {
      _apply();
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final sdk = context.read<MushafSdk>();
    final height = MediaQuery.sizeOf(context).height;
    final base = MushafSettings.standard;
    return PopScope(
      canPop: !_changed,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _leave();
      },
      child: DefaultTabController(
        length: 4,
        child: Scaffold(
          appBar: AppBar(
            title: Text(s.mushafSettings),
            actions: [
              IconButton(
                tooltip: s.reset,
                onPressed: () => _change(base.copyWith(riwaya: _draft.riwaya)),
                icon: const Icon(Icons.restart_alt_rounded),
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                SizedBox(
                  height: height * 0.36,
                  child: MushafPreview(settings: _draft, page: widget.page),
                ),
                TabBar(
                  dividerColor: c.line,
                  indicatorColor: c.primary,
                  labelColor: c.primary,
                  unselectedLabelColor: c.textSoft,
                  labelStyle: rubik(14.5, weight: 600),
                  unselectedLabelStyle: rubik(14.5),
                  tabs: [
                    Tab(text: s.riwaya),
                    Tab(text: s.colors),
                    Tab(text: s.font),
                    Tab(text: s.frames),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _Riwayat(
                        settings: _draft,
                        available: sdk.available,
                        onChanged: _change,
                      ),
                      _Colors(settings: _draft, onChanged: _change),
                      _Text(settings: _draft, onChanged: _change),
                      _Frames(
                        settings: _draft,
                        enabled: sdk.supportsFrames,
                        onChanged: _change,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _changed ? _apply : null,
                      child: Text(s.apply),
                    ),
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

/// The SDK's own page with [settings], as wide as the screen and cut at the
/// bottom. A tap shows all of it.
class MushafPreview extends StatelessWidget {
  const MushafPreview({required this.settings, this.page, super.key});

  final MushafSettings settings;
  final int? page;

  /// The start of Al-Imran.
  static const _sample = 50;

  Widget _pages(
    BuildContext context, {
    VoidCallback? onTap,
    Alignment status = Alignment.center,
  }) => context.read<MushafSdk>().pages(
    key: ValueKey(settings.riwaya),
    settings: settings.copyWith(quarterMessage: false),
    page: page ?? _sample,
    // Only the sample is known to have these ayahs.
    highlighted: page == null ? const AyahRef(3, 2) : null,
    bookmarks: page == null ? const [AyahRef(3, 4)] : const [],
    onTap: onTap,
    status: status,
  );

  void _enlarge(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (context) => Scaffold(
        backgroundColor: settings.colors[MushafPart.background],
        body: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: _pages(
                  context,
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
              PositionedDirectional(
                bottom: 12,
                end: 12,
                child: FloatingActionButton.small(
                  tooltip: S.of(context).close,
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Icon(Icons.close_rounded),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final screen = MediaQuery.sizeOf(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Container(
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(cardRadius),
          border: Border.all(color: c.gold.withValues(alpha: 0.6), width: 1.5),
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(cardRadius),
          color: settings.colors[MushafPart.background],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned.fill(
              child: ExcludeSemantics(
                child: IgnorePointer(
                  child: FittedBox(
                    fit: BoxFit.fitWidth,
                    alignment: Alignment.topCenter,
                    clipBehavior: Clip.hardEdge,
                    child: SizedBox(
                      width: screen.width,
                      height: screen.height * 0.9,
                      // Only the top of the page is seen.
                      child: _pages(context, status: const Alignment(0, -0.65)),
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Semantics(
                button: true,
                label: s.enlarge,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _enlarge(context),
                ),
              ),
            ),
            PositionedDirectional(
              bottom: 10,
              end: 10,
              child: const IgnorePointer(
                child: CircleAvatar(
                  radius: 15,
                  backgroundColor: Color(0xE607382B),
                  child: Icon(
                    Icons.open_in_full_rounded,
                    size: 14,
                    color: Palette.goldOnDeep,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const _tabPadding = EdgeInsets.fromLTRB(16, 12, 16, 16);

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, size: 18, color: c.gold),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: rubik(13, color: c.textSoft)),
          ),
        ],
      ),
    );
  }
}

class _Riwayat extends StatelessWidget {
  const _Riwayat({
    required this.settings,
    required this.available,
    required this.onChanged,
  });

  final MushafSettings settings;
  final Set<Riwaya> available;
  final ValueChanged<MushafSettings> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    return ListView(
      padding: _tabPadding,
      children: [
        if (available.length < Riwaya.values.length) _Note(s.riwayaSoon),
        RowsCard(
          children: [
            for (final riwaya in Riwaya.values)
              SettingRow(
                title: s.name(riwaya.nameAr, riwaya.nameEn),
                enabled: available.contains(riwaya),
                onTap: () => onChanged(settings.copyWith(riwaya: riwaya)),
                trailing: !available.contains(riwaya)
                    ? SoonBadge(s.soon)
                    : Icon(
                        riwaya == settings.riwaya
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_off_rounded,
                        color: riwaya == settings.riwaya
                            ? c.primary
                            : c.textFaint,
                      ),
              ),
          ],
        ),
      ],
    );
  }
}

/// The colours of the SDK's sample, and a few that go with them.
const _swatches = [
  0xFFFFFFFF, 0xFFFDF8F2, 0xFFF1E4CC, 0xFFE0C382, 0xFFAF8F6E, //
  0xFFA9812F, 0xFF7A5630, 0xFFFA050F, 0xFFB30101, 0xFF6A1B4D,
  0xFF0073C9, 0xFF10395C, 0xFF1BF802, 0xFF34A583, 0xFF0B5D46,
  0xFF14352A, 0xFF10161A, 0xFF000000, 0xFFFFFF00,
];

class _Colors extends StatefulWidget {
  const _Colors({required this.settings, required this.onChanged});

  final MushafSettings settings;
  final ValueChanged<MushafSettings> onChanged;

  @override
  State<_Colors> createState() => _ColorsState();
}

class _ColorsState extends State<_Colors> with AutomaticKeepAliveClientMixin {
  MushafPart _part = MushafPart.background;

  @override
  bool get wantKeepAlive => true;

  Color _on(Color color) =>
      _part.isHighlight ? color.withValues(alpha: 1 / 3) : color;

  void _set(Color color) => widget.onChanged(
    widget.settings.withColors(
      widget.settings.colors.change(_part, _on(color)),
    ),
  );

  Future<void> _custom() async {
    final before = widget.settings;
    final kept = await showColorPicker(
      context,
      title: S.of(context).part(_part),
      initial: before.colors[_part],
      onChanged: _set,
    );
    if (!kept) widget.onChanged(before);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final s = S.of(context);
    final c = context.palette;
    final settings = widget.settings;
    final colors = settings.colors;
    final current = colors[_part].withValues(alpha: 1).toARGB32();
    final presets = settings.night ? darkPresets : lightPresets;
    return ListView(
      padding: _tabPadding,
      children: [
        Segments(
          values: const [false, true],
          selected: settings.night,
          label: (night) => night ? s.dark : s.light,
          icon: (night) =>
              night ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
          onSelected: (night) =>
              widget.onChanged(settings.copyWith(night: night)),
        ),
        SectionTitle(s.presets),
        SizedBox(
          height: 96,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: presets.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, i) => _Preset(
              preset: presets[i],
              selected: presets[i].colors == colors,
              onTap: () =>
                  widget.onChanged(settings.withColors(presets[i].colors)),
            ),
          ),
        ),
        SectionTitle(s.customColor),
        if (settings.riwaya == Riwaya.hafsTajweed) _Note(s.tajweedColors),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final part in MushafPart.values)
              // The border comes with the frames.
              if (part != MushafPart.pageBorder ||
                  context.read<MushafSdk>().supportsFrames)
                PillChip(
                  label: s.part(part),
                  selected: part == _part,
                  leading: _Dot(colors[part].withValues(alpha: 1), size: 16),
                  onTap: () => setState(() => _part = part),
                ),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final value in _swatches)
              _Swatch(
                color: Color(value),
                selected: value == current,
                onTap: () => _set(Color(value)),
              ),
            Tooltip(
              message: s.customColor,
              child: InkWell(
                onTap: _custom,
                customBorder: const CircleBorder(),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: SweepGradient(
                      colors: [
                        Color(0xFFE05252),
                        Color(0xFFE0C352),
                        Color(0xFF52C06A),
                        Color(0xFF529FE0),
                        Color(0xFF9B52E0),
                        Color(0xFFE05252),
                      ],
                    ),
                  ),
                  child: Center(
                    child: CircleAvatar(
                      radius: 13,
                      backgroundColor: c.surface,
                      child: Icon(
                        Icons.colorize_rounded,
                        size: 15,
                        color: c.text,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot(this.color, {required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      border: Border.all(color: context.palette.textFaint, width: 0.8),
    ),
  );
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: '#${color.toARGB32().toRadixString(16).substring(2)}',
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 40,
          height: 40,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? c.primary : Colors.transparent,
              width: 2,
            ),
          ),
          child: _Dot(color, size: 32),
        ),
      ),
    );
  }
}

class _Preset extends StatelessWidget {
  const _Preset({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final MushafPreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final colors = preset.colors;
    Widget line(MushafPart part, double width, [double height = 4]) =>
        Container(
          width: width,
          height: height,
          margin: const EdgeInsets.only(bottom: 4),
          decoration: BoxDecoration(
            color: colors[part],
            borderRadius: BorderRadius.circular(3),
          ),
        );
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: 92,
          child: Column(
            children: [
              Container(
                height: 64,
                width: 92,
                decoration: BoxDecoration(
                  color: colors[MushafPart.background],
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: selected ? c.primary : c.line,
                    width: selected ? 2 : 1,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    line(MushafPart.suraHeader, 56, 9),
                    line(MushafPart.text, 60),
                    line(MushafPart.text, 60),
                    line(MushafPart.ayahNumber, 24),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                s.name(preset.nameAr, preset.nameEn),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: rubik(
                  12,
                  weight: selected ? 600 : 400,
                  color: selected ? c.primary : c.textSoft,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Text extends StatelessWidget {
  const _Text({required this.settings, required this.onChanged});

  final MushafSettings settings;
  final ValueChanged<MushafSettings> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return ListView(
      padding: _tabPadding,
      children: [
        FontSizeControl(
          step: settings.fontStep,
          onChanged: (step) => onChanged(settings.copyWith(fontStep: step)),
        ),
        const SizedBox(height: 14),
        RowsCard(
          children: [
            SettingRow.toggle(
              title: s.bold,
              value: settings.bold,
              onChanged: (on) => onChanged(settings.copyWith(bold: on)),
            ),
            SettingRow.toggle(
              title: s.showHeader,
              value: settings.showHeader,
              onChanged: (on) => onChanged(settings.copyWith(showHeader: on)),
            ),
            SettingRow.toggle(
              title: s.quarterMessage,
              value: settings.quarterMessage,
              onChanged: (on) =>
                  onChanged(settings.copyWith(quarterMessage: on)),
            ),
            SettingRow.toggle(
              title: s.showBookmarks,
              value: settings.showBookmarks,
              onChanged: (on) =>
                  onChanged(settings.copyWith(showBookmarks: on)),
            ),
          ],
        ),
      ],
    );
  }
}

class _Frames extends StatelessWidget {
  const _Frames({
    required this.settings,
    required this.enabled,
    required this.onChanged,
  });

  final MushafSettings settings;
  final bool enabled;
  final ValueChanged<MushafSettings> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return ListView(
      padding: _tabPadding,
      children: [
        if (!enabled) _Note(s.framesSoon),
        IgnorePointer(
          ignoring: !enabled,
          child: Opacity(
            opacity: enabled ? 1 : 0.5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionTitle(s.suraFrame),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final frame in SuraFrame.values)
                      PillChip(
                        label: s.name(frame.nameAr, frame.nameEn),
                        selected: enabled && frame == settings.suraFrame,
                        onTap: () =>
                            onChanged(settings.copyWith(suraFrame: frame)),
                      ),
                  ],
                ),
                SectionTitle(s.pageBorder),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final border in PageBorder.values)
                      PillChip(
                        label: s.name(border.nameAr, border.nameEn),
                        selected: enabled && border == settings.pageBorder,
                        onTap: () =>
                            onChanged(settings.copyWith(pageBorder: border)),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
