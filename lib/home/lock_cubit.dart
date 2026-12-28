import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../mushaf/mushaf_index.dart';
import 'phone_widgets.dart';

class LockEdit {
  const LockEdit({
    this.status,
    this.settings = const LockSettings(),
    this.ayah = const AyahRef(94, 6),
    this.choosing = false,
    this.busy = false,
    this.keepsCurrent = false,
    this.backgrounds = const {},
    this.text,
  });

  /// Null until the phone answers.
  final LockStatus? status;

  /// As the page has them. The lock screen gets them by the button only.
  final LockSettings settings;
  final AyahRef ayah;

  /// The switch was turned on, and nothing was applied yet.
  final bool choosing;
  final bool busy;

  /// The photo is the one that is on the lock screen, so it is not lost.
  final bool keepsCurrent;
  final Map<LockBackground, Uint8List> backgrounds;

  /// The ayah and its place as the phone draws them, clear behind.
  final Uint8List? text;

  bool get open => choosing || (status?.on ?? false);

  LockEdit copyWith({
    LockStatus? status,
    LockSettings? settings,
    AyahRef? ayah,
    bool? choosing,
    bool? busy,
    bool? keepsCurrent,
    Map<LockBackground, Uint8List>? backgrounds,
    Uint8List? text,
  }) => LockEdit(
    status: status ?? this.status,
    settings: settings ?? this.settings,
    ayah: ayah ?? this.ayah,
    choosing: choosing ?? this.choosing,
    busy: busy ?? this.busy,
    keepsCurrent: keepsCurrent ?? this.keepsCurrent,
    backgrounds: backgrounds ?? this.backgrounds,
    text: text ?? this.text,
  );
}

/// The page of the ayah on the lock screen.
class LockCubit extends Cubit<LockEdit> {
  LockCubit(this._phone) : super(const LockEdit());

  final PhoneWidgets _phone;

  Future<void> load() async {
    final status = await _phone.lockStatus(opening: true);
    if (isClosed) return;
    emit(
      LockEdit(status: status, settings: status.settings, ayah: status.ayah),
    );
    unawaited(_drawText());
    for (final background in LockBackground.values) {
      if (background != LockBackground.photo || status.hasPhoto) {
        await _drawBackground(background);
      }
    }
  }

  void choose(bool choosing) => emit(state.copyWith(choosing: choosing));

  void setMethod(LockMethod method) =>
      _edit(state.settings.copyWith(method: method));

  void setBackground(LockBackground background) =>
      _edit(state.settings.copyWith(background: background));

  /// The one that was not picked leaves everything as it is.
  Future<PhotoPick> pickPhoto() => _pick(_phone.pickPhoto, current: false);

  /// The picture that is on the lock screen now.
  Future<PhotoPick> currentPhoto({bool ask = false}) =>
      _pick(() => _phone.currentPhoto(ask: ask), current: true);

  Future<PhotoPick> _pick(
    Future<PhotoPick> Function() from, {
    required bool current,
  }) async {
    final PhotoPick pick;
    try {
      pick = await from();
    } on PlatformException {
      return PhotoPick.failed;
    }
    if (pick == PhotoPick.picked && !isClosed) {
      emit(state.copyWith(keepsCurrent: current));
      await _drawBackground(LockBackground.photo);
      setBackground(LockBackground.photo);
    }
    return pick;
  }

  Future<void> removePhoto() async {
    await _phone.removePhoto();
    await load();
  }

  void setSize(LockTextSize size) => _edit(state.settings.copyWith(size: size));

  /// While it is dragged. [setFrame] draws the text again.
  void dragFrame(LockFrame frame) =>
      emit(state.copyWith(settings: state.settings.copyWith(frame: frame)));

  void setFrame(LockFrame frame) =>
      _edit(state.settings.copyWith(frame: frame));

  Future<void> anotherAyah() async {
    final ayah = await _phone.anotherAyah(state.ayah);
    if (isClosed) return;
    emit(state.copyWith(ayah: ayah));
    await _drawText();
  }

  /// [agreed]: the wallpaper that is there may go.
  Future<LockResult> apply({bool agreed = false}) async {
    final keeps =
        state.keepsCurrent && state.settings.background == LockBackground.photo;
    emit(state.copyWith(busy: true));
    LockResult result;
    try {
      result =
          state.settings.method == LockMethod.notification &&
              !await _phone.askNotifications()
          ? LockResult.notAllowed
          : await _phone.applyLock(
              state.settings,
              state.ayah,
              agreed: agreed || keeps,
            );
    } on PlatformException {
      result = LockResult.failed;
    }
    if (isClosed) return result;
    if (result != LockResult.done) {
      emit(state.copyWith(busy: false));
      return result;
    }
    final status = await _phone.lockStatus();
    if (isClosed) return result;
    // From here another picture may come to the lock screen.
    emit(
      state.copyWith(
        status: status,
        choosing: false,
        busy: false,
        keepsCurrent: false,
      ),
    );
    return result;
  }

  Future<void> openNotificationSettings() => _phone.openNotificationSettings();

  /// Null when the phone could not.
  Future<LockStop?> stop() async {
    emit(state.copyWith(busy: true));
    final LockStop stop;
    try {
      stop = await _phone.stopLock();
    } on PlatformException {
      if (!isClosed) emit(state.copyWith(busy: false));
      return null;
    }
    final status = await _phone.lockStatus();
    if (!isClosed) {
      emit(state.copyWith(status: status, choosing: false, busy: false));
    }
    return stop;
  }

  void _edit(LockSettings settings) {
    emit(state.copyWith(settings: settings));
    unawaited(_drawText());
  }

  Future<void> _drawText() async {
    final (settings, ayah) = (state.settings, state.ayah);
    final Uint8List text;
    try {
      text = await _phone.lockText(settings, ayah);
    } on PlatformException {
      return;
    }
    // A newer one is on its way.
    if (isClosed || state.settings != settings || state.ayah != ayah) return;
    emit(state.copyWith(text: text));
  }

  Future<void> _drawBackground(LockBackground background) async {
    final Uint8List picture;
    try {
      picture = await _phone.lockBackground(background);
    } on PlatformException {
      return;
    }
    if (isClosed) return;
    emit(
      state.copyWith(backgrounds: {...state.backgrounds, background: picture}),
    );
  }
}
