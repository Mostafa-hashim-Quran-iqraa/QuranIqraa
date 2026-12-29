import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/app_settings.dart';
import 'app/store.dart';
import 'app/strings.dart';
import 'audio/ayah_files.dart';
import 'audio/just_recitation_audio.dart';
import 'audio/old_reciters.dart';
import 'audio/reciters_cubit.dart';
import 'home/android_widgets.dart';
import 'sdk/quran_lib_sdk.dart';
import 'voice/voice_ear.dart';
import 'voice/voice_model_cubit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = Store(await SharedPreferences.getInstance());
  final support = await getApplicationSupportDirectory();
  final files = AyahFiles(Directory(p.join(support.path, 'audio')));
  moveOldDownloads(files.root);
  final settings = AppSettingsCubit(store);
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Rubik',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
    yield LicenseEntryWithLineBreaks([
      'Muaalem FastConformer (obadx)',
    ], await rootBundle.loadString('assets/voice/QML-LICENSE.txt'));
    yield LicenseEntryWithLineBreaks([
      'Quran text for the voice search (tanzil.net, quran-transcript)',
    ], await rootBundle.loadString('assets/voice/TEXT-LICENSE.txt'));
    yield LicenseEntryWithLineBreaks([
      'Lock screen pictures (Wikimedia Commons)',
    ], await rootBundle.loadString('assets/lock/CREDITS.txt'));
  });
  runApp(
    QuranApp(
      store: store,
      settings: settings,
      sdk: QuranLibSdk(),
      files: files,
      reciters: RecitersCubit(store),
      voiceModel: VoiceModelCubit(
        store,
        Directory(p.join(support.path, 'voice')),
      ),
      ear: PhoneVoiceEar(),
      widgets: Platform.isAndroid ? AndroidWidgets() : null,
      audio: JustRecitationAudio(
        files: files,
        labels: (clip) {
          final s = S(settings.state.language == 'ar');
          return (
            title: s.place(
              s.name(clip.surahAr, clip.surahEn),
              clip.step.ayah.ayah,
            ),
            reciter: s.name(clip.reciter.nameAr, clip.reciter.nameEn),
            channel: s.audioLibrary,
          );
        },
      ),
    ),
  );
}
