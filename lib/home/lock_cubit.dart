import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../mushaf/mushaf_index.dart';
import 'lock_gallery.dart';
import 'phone_widgets.dart';

class LockEdit {
  const LockEdit({
    this.status,
    this.settings = const LockSettings(),
    this.ayah = const AyahRef(94, 6),
    this.choosing = false,
    this.busy = false,
    this.keepsCurrent = false,
    this.photo,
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

  /// The reader's own, when there is one.
  final Uint8List? photo;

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
    Uint8List? photo,
    Uint8List? text,
  }) => LockEdit(
    status: status ?? this.status,
    settings: settings ?? this.settings,
    ayah: ayah ?? this.ayah,
    choosing: choosing ?? this.choosing,
    busy: busy ?? this.busy,
    keepsCurrent: keepsCurrent ?? this.keepsCurrent,
    photo: photo ?? this.photo,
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
    if (status.hasPhoto) await _readPhoto();
  }

  void choose(bool choosing) => emit(state.copyWith(choosing: choosing));

  /// Another picture begins uncut.
  void setBackground(String background) {
    if (background != state.settings.background) _lay(background);
  }

  void _lay(String background) => emit(
    state.copyWith(
      settings: state.settings.copyWith(
        background: background,
        crop: const LockCrop(),
      ),
    ),
  );

  void setCrop(LockCrop crop) =>
      emit(state.copyWith(settings: state.settings.copyWith(crop: crop)));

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
      await _readPhoto();
      if (!isClosed) _lay(lockPhoto);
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
    final keeps = state.keepsCurrent && state.settings.background == lockPhoto;
    emit(state.copyWith(busy: true));
    LockResult result;
    try {
      result = await _phone.applyLock(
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

  /// The silent notification, at once. False when it could not be shown: the
  /// notifications are off.
  Future<bool> setNotice(bool on) async {
    emit(state.copyWith(busy: true));
    var done = false;
    try {
      if (on) {
        done = await _phone.askNotifications() && await _phone.showNotice();
      } else {
        await _phone.hideNotice();
        done = true;
      }
    } on PlatformException {
      // It is as it was.
    }
    final status = await _phone.lockStatus();
    if (!isClosed) emit(state.copyWith(status: status, busy: false));
    return done;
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
    if (isClosed ||
        state.settings.frame != settings.frame ||
        state.settings.size != settings.size ||
        state.ayah != ayah) {
      return;
    }
    emit(state.copyWith(text: text));
  }

  Future<void> _readPhoto() async {
    final Uint8List photo;
    try {
      photo = await _phone.lockPhotoFile();
    } on PlatformException {
      return;
    }
    if (!isClosed) emit(state.copyWith(photo: photo));
  }
}
