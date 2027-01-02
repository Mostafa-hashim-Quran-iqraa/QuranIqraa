import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_iqraa/app/store.dart';
import 'package:quran_iqraa/audio/recitation_audio.dart';
import 'package:quran_iqraa/audio/reciters.dart';
import 'package:quran_iqraa/home/lock_gallery.dart';
import 'package:quran_iqraa/home/phone_widgets.dart';
import 'package:quran_iqraa/library/adhkar.dart';
import 'package:quran_iqraa/mushaf/mushaf_index.dart';
import 'package:quran_iqraa/mushaf/mushaf_settings.dart';
import 'package:quran_iqraa/mushaf/riwaya.dart';
import 'package:quran_iqraa/sdk/mushaf_sdk.dart';
import 'package:quran_iqraa/voice/voice_ear.dart';
import 'package:quran_iqraa/voice/voice_model_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Al-Fatiha on page 1, Al-Baqarah (4 ayahs here) on 2, at-Tawbah (2) on 187,
/// an-Nas (3) on 604.
MushafIndex sampleIndex() {
  Surah surah(int number, String ar, String en, int page, List<String> texts) =>
      Surah(
        number: number,
        nameAr: ar,
        nameEn: en,
        ayahs: [
          for (final (i, text) in texts.indexed)
            Ayah(
              ref: AyahRef(number, i + 1),
              page: page,
              juz: page < 22 ? 1 : 30,
              text: text,
              plain: text,
            ),
        ],
      );
  return MushafIndex(
    surahs: [
      surah(1, 'الفاتحة', 'Al-Fatihah', 1, [
        'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ',
        'ٱلۡحَمۡدُ لِلَّهِ رَبِّ ٱلۡعَٰلَمِينَ',
      ]),
      surah(2, 'البقرة', 'Al-Baqarah', 2, [
        'الٓمٓ',
        'ذَٰلِكَ',
        'ٱلَّذِينَ',
        'وَٱلَّذِينَ',
      ]),
      surah(3, 'آل عمران', "Ali 'Imran", 50, ['الٓمٓ', 'ٱللَّهُ']),
    ],
    quarters: const [
      Quarter(number: 1, ayah: AyahRef(1, 1), page: 1, text: 'بِسۡمِ'),
      Quarter(number: 2, ayah: AyahRef(2, 2), page: 2, text: 'ذَٰلِكَ'),
    ],
  );
}

/// As `recitations.json` has them.
const recitations = [
  {
    'reciter': 'husary',
    'riwayah': 'hafs-an-asim',
    'style': 'murattal',
    'name_ar': 'محمود خليل الحصري',
    'name_en': 'Mahmoud Khalil Al-Husary',
    'bitrate_kbps': 128,
    'broken_ayahs': <String>[],
  },
  {
    'reciter': 'al-banna',
    'riwayah': 'hafs-an-asim',
    'style': 'mujawwad',
    'name_ar': 'محمود علي البنا',
    'name_en': 'Mahmoud Ali Al-Banna',
    'bitrate_kbps': 32,
    'broken_ayahs': ['002/003', '003/002'],
  },
  {
    'reciter': 'yassin',
    'riwayah': 'warsh-an-nafi',
    'style': 'murattal',
    'name_ar': 'ياسين الجزائري',
    'name_en': 'Yassin Al-Jazaery',
    'bitrate_kbps': 64,
    'broken_ayahs': <String>[],
  },
];

final reciters = [for (final r in recitations) Reciter.fromJson(r)!];

class FakeMushafSdk implements MushafSdk {
  /// Fails the first time when true.
  bool failsOnce = false;

  /// In the settings' preview.
  late MushafSettings preview;

  /// The reader's own settings and callbacks.
  late MushafSettings shown;
  late ValueChanged<int>? onPage;
  VoidCallback? onTap;
  AyahPressed? onAyahPressed;
  AyahRef? highlighted;
  List<AyahRef> bookmarks = const [];
  Set<String> mistakes = const {};
  Set<String> hidden = const {};
  String? reading;
  ValueChanged<WordRef>? onMistake;
  final turned = <int>[];

  @override
  Set<Riwaya> available = {Riwaya.hafs, Riwaya.hafsTajweed};

  /// Until it is completed the Mushaf is not ready.
  Completer<void>? opening;

  /// What a first download tells, in place of a Mushaf that is here.
  StreamController<SdkSetup>? downloading;

  @override
  bool get supportsFrames => false;

  @override
  String fontFamily(Riwaya riwaya) => 'Rubik';

  @override
  Stream<SdkSetup> prepare(Riwaya riwaya) async* {
    await opening?.future;
    if (downloading case final told?) {
      yield* told.stream;
      return;
    }
    if (failsOnce) {
      failsOnce = false;
      yield const SdkFailed();
    } else {
      yield const SdkReady();
    }
  }

  @override
  Future<MushafIndex> index(Riwaya riwaya) async => sampleIndex();

  @override
  Future<List<WordRef>> words(Riwaya riwaya, int page) async => [
    for (final surah in sampleIndex().surahs)
      for (final ayah in surah.ayahs)
        if (ayah.page == page)
          for (final (i, text) in ayah.text.split(' ').indexed)
            WordRef(ayah.ref, i + 1, text),
  ];

  @override
  MushafTurner turner() => _Turner(this);

  @override
  Widget pages({
    Key? key,
    required MushafSettings settings,
    required int page,
    MushafTurner? turner,
    AyahRef? highlighted,
    List<AyahRef> bookmarks = const [],
    Set<String> mistakes = const {},
    Set<String> hidden = const {},
    String? reading,
    ValueChanged<int>? onPage,
    VoidCallback? onTap,
    AyahPressed? onAyahPressed,
    ValueChanged<WordRef>? onMistake,
    Alignment status = Alignment.center,
  }) {
    final pages = ColoredBox(
      key: key,
      color: settings.colors[MushafPart.background],
      child: const SizedBox.expand(),
    );
    if (turner == null) {
      preview = settings;
      return pages;
    }
    shown = settings;
    this.onPage = onPage;
    this.onTap = onTap;
    this.onAyahPressed = onAyahPressed;
    this.highlighted = highlighted;
    this.bookmarks = bookmarks;
    this.mistakes = mistakes;
    this.hidden = hidden;
    this.reading = reading;
    this.onMistake = onMistake;
    return pages;
  }
}

class _Turner implements MushafTurner {
  _Turner(this.sdk);

  final FakeMushafSdk sdk;

  @override
  void goTo(int page) {
    sdk.turned.add(page);
    sdk.onPage?.call(page);
  }

  @override
  void dispose() {}
}

class FakeAudio implements RecitationAudio {
  final _states = StreamController<RecitationAudioState>.broadcast(sync: true);
  final sent = StreamController<RecitationCommand>.broadcast(sync: true);

  RecitationClip? clip;
  RecitationClip? Function(RecitationClip)? next;
  Duration position = Duration.zero;
  double speed = 1;
  bool playing = false;
  int opened = 0;
  int requeued = 0;

  @override
  Stream<RecitationAudioState> get states => _states.stream;

  @override
  Stream<RecitationCommand> get commands => sent.stream;

  @override
  Future<void> open(
    RecitationClip clip, {
    required RecitationClip? Function(RecitationClip clip) next,
    Duration position = Duration.zero,
  }) async {
    opened++;
    this.clip = clip;
    this.next = next;
    this.position = position;
    playing = true;
    _states.add(RecitationAudioState(clip: clip, playing: true));
  }

  /// The clip ends; the next one starts, or the playing is over.
  void finishClip() {
    final following = next!(clip!);
    if (following == null) {
      _states.add(RecitationAudioState(clip: clip, ended: true));
    } else {
      clip = following;
      _states.add(RecitationAudioState(clip: clip, playing: true));
    }
  }

  void progress(Duration position) => _states.add(
    RecitationAudioState(clip: clip, playing: true, position: position),
  );

  void fail(RecitationProblem problem) => _states.add(
    RecitationAudioState(
      clip: clip,
      position: const Duration(seconds: 2),
      problem: problem,
    ),
  );

  @override
  Future<void> requeue() async => requeued++;

  @override
  Future<void> play() async => playing = true;

  @override
  Future<void> pause() async => playing = false;

  @override
  Future<void> stop() async => playing = false;

  @override
  Future<void> setSpeed(double speed) async => this.speed = speed;
}

class FakeEar implements VoiceEar {
  late StreamController<VoiceEvent> events;
  int opened = 0;
  bool open = false;
  bool finished = false;

  @override
  Stream<VoiceEvent> listen(VoiceModelFiles model) {
    opened++;
    open = true;
    events = StreamController(sync: true, onCancel: () => open = false);
    return events.stream;
  }

  @override
  Future<void> finish() async => finished = true;

  /// Where a review started, and where it went.
  final followed = <AyahRef>[];

  @override
  Stream<VoiceEvent> follow(VoiceModelFiles model, AyahRef from) {
    followed.add(from);
    return listen(model);
  }

  @override
  void followFrom(AyahRef from) => followed.add(from);
}

class FakePhoneWidgets implements PhoneWidgets {
  Future<void> Function(WidgetCommand command)? press;
  void Function(WidgetPlace place)? tap;
  final shown = <WidgetsSnapshot>[];

  @override
  void listen({
    required Future<void> Function(WidgetCommand command) onCommand,
    required void Function(WidgetPlace place) onPlace,
  }) {
    press = onCommand;
    tap = onPlace;
  }

  @override
  Future<void> show(WidgetsSnapshot snapshot) async => shown.add(snapshot);

  WidgetsSettings settings = const WidgetsSettings();
  final added = <WidgetKind>[];
  final previews = <(WidgetKind, WidgetStyle)>[];
  bool previewFails = false;

  @override
  Future<WidgetsSettings> read() async => settings;

  @override
  Future<void> setStyle(WidgetKind kind, WidgetStyle style) async =>
      settings = settings.copyWith(styles: {...settings.styles, kind: style});

  @override
  Future<void> setChange(AyahChange change) async {
    changes.add(change);
    settings = settings.copyWith(change: change);
  }

  @override
  Future<void> add(WidgetKind kind) async => added.add(kind);

  @override
  Future<Uint8List> preview(WidgetKind kind, WidgetStyle style) async {
    previews.add((kind, style));
    if (previewFails) throw PlatformException(code: 'preview');
    return File('assets/logo.png').readAsBytesSync();
  }

  final changes = <AyahChange>[];
  LockStatus lock = const LockStatus();
  PhotoPick pick = PhotoPick.picked;
  LockResult result = LockResult.done;
  final applied = <LockSettings>[];
  final appliedAyahs = <AyahRef>[];
  int stopped = 0;
  int opened = 0;

  /// The reader changed the wallpaper while the page was open.
  bool changed = false;
  bool broken = false;
  bool allowsNotifications = true;
  int asked = 0;
  int settingsOpened = 0;
  bool photoRemoved = false;

  @override
  Future<LockStatus> lockStatus({bool opening = false}) async {
    if (opening) opened++;
    return lock;
  }

  @override
  Future<PhotoPick> pickPhoto() async => pick;

  /// Whether the reader allowed to read the lock screen's picture.
  bool mayRead = true;

  /// What the reader answers when asked.
  bool willAllow = true;
  int askedToRead = 0;

  @override
  Future<PhotoPick> currentPhoto({bool ask = false}) async {
    if (!mayRead && ask) {
      askedToRead++;
      mayRead = willAllow;
    }
    return mayRead ? pick : PhotoPick.notAllowed;
  }

  @override
  Future<void> removePhoto() async {
    photoRemoved = true;
    lock = LockStatus(
      on: lock.on,
      settings: lock.settings,
      notice: lock.notice,
    );
  }

  @override
  Future<Uint8List> lockPhotoFile() async =>
      File('assets/logo.png').readAsBytesSync();

  @override
  Future<Uint8List> lockText(LockSettings settings, AyahRef ayah) async =>
      File('assets/logo.png').readAsBytesSync();

  @override
  Future<AyahRef> anotherAyah(AyahRef after) async => const AyahRef(2, 152);

  @override
  Future<LockResult> applyLock(
    LockSettings settings,
    AyahRef ayah, {
    bool agreed = false,
  }) async {
    if (broken) throw PlatformException(code: 'lock');
    if (result != LockResult.notAllowed && !agreed && (changed || !lock.on)) {
      return LockResult.notOurs;
    }
    applied.add(settings);
    appliedAyahs.add(ayah);
    if (result == LockResult.done) {
      lock = LockStatus(
        on: true,
        settings: settings,
        ayah: ayah,
        notice: lock.notice,
      );
    }
    return result;
  }

  @override
  Future<LockStop> stopLock() async {
    if (broken) throw PlatformException(code: 'lock');
    stopped++;
    final photo = lock.settings.background == lockPhoto;
    lock = LockStatus(
      settings: lock.settings,
      hasPhoto: lock.hasPhoto,
      notice: lock.notice,
    );
    return photo ? LockStop.photoBack : LockStop.removed;
  }

  void _notice(bool on) => lock = LockStatus(
    on: lock.on,
    settings: lock.settings,
    ayah: lock.ayah,
    hasPhoto: lock.hasPhoto,
    fixedOnly: lock.fixedOnly,
    notice: on,
  );

  @override
  Future<bool> showNotice() async {
    if (broken) throw PlatformException(code: 'lock');
    _notice(true);
    return true;
  }

  @override
  Future<void> hideNotice() async => _notice(false);

  @override
  Future<bool> askNotifications() async {
    asked++;
    return allowsNotifications;
  }

  final reminders = <DayPart, int>{};

  @override
  Future<AdhkarReminders> adhkarReminders() async =>
      AdhkarReminders(times: {...reminders}, allowed: allowsNotifications);

  @override
  Future<void> setAdhkarReminder(DayPart part, int? minutes) async =>
      minutes == null ? reminders.remove(part) : reminders[part] = minutes;

  @override
  Future<void> openNotificationSettings() async => settingsOpened++;
}

Future<Store> emptyStore([Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues(values);
  return Store(await SharedPreferences.getInstance());
}
