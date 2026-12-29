import 'dart:async';
import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../home/lock_cubit.dart';
import '../home/lock_gallery.dart';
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
    showMessage(
      context,
      stop == null ? s.lockApplied(LockResult.failed) : s.lockStopped(stop),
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

  Future<void> _photo() async {
    if (_cubit.state.photo == null) {
      return _cubit.state.status!.canTakeCurrent ? _current() : _pick();
    }
    _cubit.setBackground(lockPhoto);
  }

  Future<void> _notice(bool on) async {
    final done = await _cubit.setNotice(on);
    if (!mounted) return;
    if (on && !done) {
      final s = S.of(context);
      final open = await confirm(
        context,
        title: s.lockNotice,
        hint: s.noticeRefused,
        action: s.noticeSettings,
      );
      if (open) unawaited(_cubit.openNotificationSettings());
      return;
    }
    unawaited(context.read<WidgetsCubit>().read());
  }

  Future<void> _unseen() async {
    final s = S.of(context);
    final open = await confirm(
      context,
      title: s.noticeUnseen,
      hint: s.noticeHint,
      action: s.noticeSettings,
    );
    if (open) unawaited(_cubit.openNotificationSettings());
  }

  static ImageProvider? _picture(LockEdit state) {
    if (state.settings.background != lockPhoto) {
      return AssetImage(galleryAsset(state.settings.background));
    }
    final photo = state.photo;
    return photo == null ? null : MemoryImage(photo);
  }

  Future<void> _apply() async {
    final s = S.of(context);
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
    showMessage(context, s.lockApplied(result));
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
    final notice = status?.notice ?? false;
    final fixedOnly = state.open && (status?.fixedOnly ?? false);
    final photoOnLock =
        status != null && status.on && status.settings.background == lockPhoto;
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
                        icon: Icons.wallpaper_rounded,
                        title: s.lockWallpaper,
                        hint: s.lockWallpaperHint,
                        value: state.open,
                        onChanged: (on) {
                          if (!state.busy) unawaited(_switch(on));
                        },
                      ),
                      SettingRow.toggle(
                        icon: Icons.notifications_none_rounded,
                        title: s.lockNotice,
                        hint: s.lockNoticeHint,
                        value: notice,
                        onChanged: (on) {
                          if (!state.busy) unawaited(_notice(on));
                        },
                      ),
                    ],
                  ),
                  if (notice)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(
                        onPressed: _unseen,
                        child: Text(s.noticeUnseen),
                      ),
                    ),
                  if (status.changedOutside && !state.open) ...[
                    const SizedBox(height: 10),
                    Text(s.lockWentOff, style: rubik(13.5, color: c.textSoft)),
                  ],
                  if (status.noticeForbidden && !notice) ...[
                    const SizedBox(height: 10),
                    Text(
                      s.noticeWentOff,
                      style: rubik(13.5, color: c.textSoft),
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(
                        onPressed: _cubit.openNotificationSettings,
                        child: Text(s.noticeSettings),
                      ),
                    ),
                  ],
                  if (state.open) ...[
                    SectionTitle(s.lockBackground),
                    SizedBox(
                      height: 142,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _Background(
                            name: s.yourPhoto,
                            picture: switch (state.photo) {
                              final photo? => MemoryImage(photo),
                              null => null,
                            },
                            selected: settings.background == lockPhoto,
                            onTap: _photo,
                          ),
                          for (final picture in lockGallery)
                            _Background(
                              name: s.galleryPicture(picture),
                              picture: AssetImage(picture.asset),
                              selected: settings.background == picture.id,
                              onTap: () => _cubit.setBackground(picture.id),
                            ),
                        ],
                      ),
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
                          picture: _picture(state),
                          crop: settings.crop,
                          onCrop: _cubit.setCrop,
                          text: state.text,
                          onDrag: _cubit.dragFrame,
                          onDragEnd: _cubit.setFrame,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${s.cropHint}\n${s.dragHint}',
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
                  if ((state.open || notice) && change != null) ...[
                    SectionTitle(s.ayahChange),
                    IgnorePointer(
                      ignoring: fixedOnly && !notice,
                      child: Opacity(
                        opacity: fixedOnly && !notice ? 0.5 : 1,
                        child: Segments(
                          values: AyahChange.values,
                          selected: fixedOnly && !notice
                              ? AyahChange.fixed
                              : change,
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
    required this.name,
    required this.picture,
    required this.selected,
    required this.onTap,
  });

  final String name;

  /// Null before there is one.
  final ImageProvider? picture;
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
          child: SizedBox(
            width: 76,
            child: Column(
              children: [
                Container(
                  height: 106,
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
                        final picture? => Image(
                          image: ResizeImage(
                            picture,
                            width: 420,
                            height: 420,
                            policy: ResizeImagePolicy.fit,
                          ),
                          fit: BoxFit.cover,
                          gaplessPlayback: true,
                          excludeFromSemantics: true,
                          errorBuilder: (_, _, _) => const SizedBox(),
                        ),
                        null => Icon(
                          Icons.add_photo_alternate_outlined,
                          color: c.textSoft,
                        ),
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textScaler: TextScaler.noScaling,
                  style: rubik(
                    12.5,
                    weight: selected ? 600 : 400,
                    color: selected ? c.primary : c.textSoft,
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
