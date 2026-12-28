import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../home/lock_cubit.dart';
import '../home/phone_widgets.dart';
import '../home/widgets_cubit.dart';
import '../widgets/controls.dart';
import '../widgets/lock_preview.dart';

/// The ayah on the lock screen: its background, place and size.
class LockAyahPage extends StatefulWidget {
  const LockAyahPage({super.key});

  @override
  State<LockAyahPage> createState() => _LockAyahPageState();
}

class _LockAyahPageState extends State<LockAyahPage> {
  static const _places = [0.36, 0.56, 0.78];

  LockCubit get _cubit => context.read<LockCubit>();

  @override
  void initState() {
    super.initState();
    unawaited(_cubit.load());
    unawaited(context.read<WidgetsCubit>().read());
  }

  Future<void> _switch(bool on) async {
    if (on || !_cubit.state.status!.on) return _cubit.choose(on);
    final stop = await _cubit.stop();
    if (!mounted) return;
    final s = S.of(context);
    final method = _cubit.state.settings.method;
    showMessage(
      context,
      stop == null
          ? s.lockApplied(LockResult.failed, method)
          : s.lockStopped(stop),
    );
  }

  Future<void> _pick() async {
    final pick = await _cubit.pickPhoto();
    if (mounted && pick == PhotoPick.failed) {
      showMessage(context, S.of(context).photoFailed);
    }
  }

  /// The picture on the lock screen now. The reader is told why before the
  /// phone asks.
  Future<void> _current() async {
    final s = S.of(context);
    var pick = await _cubit.currentPhoto();
    if (!mounted) return;
    if (pick == PhotoPick.notAllowed) {
      final agreed = await confirm(
        context,
        title: s.currentPhoto,
        hint: s.currentPhotoWhy,
        action: s.agree,
      );
      if (!agreed || !mounted) return;
      pick = await _cubit.currentPhoto(ask: true);
      if (!mounted) return;
    }
    final message = s.currentPhotoTaken(pick);
    if (message != null) showMessage(context, message);
  }

  Future<void> _background(LockBackground background) async {
    if (background == LockBackground.photo &&
        !_cubit.state.backgrounds.containsKey(background)) {
      return _cubit.state.status!.canTakeCurrent ? _current() : _pick();
    }
    _cubit.setBackground(background);
  }

  Future<void> _apply() async {
    final s = S.of(context);
    final method = _cubit.state.settings.method;
    var result = await _cubit.apply();
    if (!mounted) return;
    if (result == LockResult.notOurs) {
      final agreed = await confirm(
        context,
        title: s.lockWarningTitle,
        hint: s.lockWarning(
          canTakeCurrent: _cubit.state.status!.canTakeCurrent,
        ),
        action: s.agree,
      );
      if (!agreed || !mounted) return;
      result = await _cubit.apply(agreed: true);
      if (!mounted) return;
    }
    showMessage(context, s.lockApplied(result, method));
    unawaited(context.read<WidgetsCubit>().read());
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final state = context.watch<LockCubit>().state;
    final status = state.status;
    final settings = state.settings;
    final change = context.watch<WidgetsCubit>().state.settings?.change;
    final onWallpaper = settings.method == LockMethod.wallpaper;
    final fixedOnly = onWallpaper && (status?.fixedOnly ?? false);
    final photoOnLock =
        status != null &&
        status.on &&
        status.settings.method == LockMethod.wallpaper &&
        status.settings.background == LockBackground.photo;
    return Scaffold(
      appBar: AppBar(title: Text(s.lockAyah)),
      bottomNavigationBar: !state.open
          ? null
          : SafeArea(
              minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: FilledButton(
                onPressed: state.busy ? null : _apply,
                child: Text(s.lockApply),
              ),
            ),
      body: status == null
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  RowsCard(
                    children: [
                      SettingRow.toggle(
                        icon: Icons.lock_outline_rounded,
                        title: s.lockAyah,
                        hint: s.lockAyahHint,
                        value: state.open,
                        onChanged: (on) {
                          if (!state.busy) unawaited(_switch(on));
                        },
                      ),
                    ],
                  ),
                  if (status.changedOutside && !state.open) ...[
                    const SizedBox(height: 10),
                    Text(
                      s.lockWentOff(status.settings.method),
                      style: rubik(13.5, color: c.textSoft),
                    ),
                  ],
                  if (state.open) ...[
                    const SizedBox(height: 12),
                    Segments(
                      values: LockMethod.values,
                      selected: settings.method,
                      label: s.lockMethodName,
                      onSelected: _cubit.setMethod,
                    ),
                  ],
                  if (state.open && !onWallpaper) ...[
                    const SizedBox(height: 14),
                    Text(s.noticeHint, style: rubik(13.5, color: c.textSoft)),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(
                        onPressed: _cubit.openNotificationSettings,
                        child: Text(s.noticeSettings),
                      ),
                    ),
                  ],
                  if (state.open && onWallpaper) ...[
                    SectionTitle(s.lockBackground),
                    Row(
                      children: [
                        for (final background in LockBackground.values)
                          Expanded(
                            child: _Background(
                              background: background,
                              picture: state.backgrounds[background],
                              selected: background == settings.background,
                              onTap: () => _background(background),
                            ),
                          ),
                      ],
                    ),
                    Wrap(
                      children: [
                        if (status.canTakeCurrent)
                          TextButton(
                            onPressed: _current,
                            child: Text(s.currentPhoto),
                          ),
                        TextButton(
                          onPressed: _pick,
                          child: Text(s.galleryPhoto),
                        ),
                      ],
                    ),
                    SectionTitle(s.ayahPlace),
                    Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: min(
                            280,
                            MediaQuery.sizeOf(context).height *
                                0.66 /
                                status.aspect,
                          ),
                        ),
                        child: LockPreview(
                          aspect: status.aspect,
                          frame: settings.frame,
                          background: state.backgrounds[settings.background],
                          text: state.text,
                          dark: settings.background == LockBackground.cream,
                          onDrag: _cubit.dragFrame,
                          onDragEnd: _cubit.setFrame,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      s.dragHint,
                      textAlign: TextAlign.center,
                      style: rubik(12.5, color: c.textSoft),
                    ),
                    Center(
                      child: TextButton.icon(
                        onPressed: _cubit.anotherAyah,
                        icon: const Icon(Icons.refresh_rounded),
                        label: Text(s.anotherAyah),
                      ),
                    ),
                    Segments(
                      values: _places,
                      selected: _places
                          .where(
                            (at) => (settings.frame.middle - at).abs() < 0.005,
                          )
                          .firstOrNull,
                      label: (at) => s.quickPlace(_places.indexOf(at!)),
                      onSelected: (at) =>
                          _cubit.setFrame(settings.frame.centredAt(at!)),
                    ),
                    SectionTitle(s.lockTextSize),
                    Segments(
                      values: LockTextSize.values,
                      selected: settings.size,
                      label: s.lockTextSizeName,
                      onSelected: _cubit.setSize,
                    ),
                  ],
                  if (state.open && change != null) ...[
                    SectionTitle(s.ayahChange),
                    IgnorePointer(
                      ignoring: fixedOnly,
                      child: Opacity(
                        opacity: fixedOnly ? 0.5 : 1,
                        child: Segments(
                          values: AyahChange.values,
                          selected: fixedOnly ? AyahChange.fixed : change,
                          label: s.ayahChangeName,
                          onSelected: context.read<WidgetsCubit>().setChange,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      fixedOnly ? s.lockFixedOnly : s.ayahChangeHint,
                      style: rubik(12.5, color: c.textSoft),
                    ),
                  ],
                  // The one on the lock screen is needed until it is off.
                  if (status.hasPhoto && !photoOnLock)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(
                        onPressed: _cubit.removePhoto,
                        child: Text(s.removePhoto),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class _Background extends StatelessWidget {
  const _Background({
    required this.background,
    required this.picture,
    required this.selected,
    required this.onTap,
  });

  final LockBackground background;
  final Uint8List? picture;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Column(
            children: [
              Container(
                height: 104,
                width: double.infinity,
                foregroundDecoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selected ? c.primary : c.line,
                    width: selected ? 2.5 : 1,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: ColoredBox(
                    color: c.field,
                    child: switch (picture) {
                      final picture? => Image.memory(
                        picture,
                        fit: BoxFit.cover,
                        cacheWidth: 240,
                        gaplessPlayback: true,
                        excludeFromSemantics: true,
                        errorBuilder: (_, _, _) => const SizedBox(),
                      ),
                      null => Icon(
                        background == LockBackground.photo
                            ? Icons.add_photo_alternate_outlined
                            : null,
                        color: c.textSoft,
                      ),
                    },
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                S.of(context).lockBackgroundName(background),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: rubik(
                  13,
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
