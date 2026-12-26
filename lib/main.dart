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
import 'sdk/quran_lib_sdk.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final store = Store(await SharedPreferences.getInstance());
  final support = await getApplicationSupportDirectory();
  final files = AyahFiles(Directory(p.join(support.path, 'audio')));
  final settings = AppSettingsCubit(store);
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Rubik',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  runApp(
    QuranApp(
      store: store,
      settings: settings,
      sdk: QuranLibSdk(),
      files: files,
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
