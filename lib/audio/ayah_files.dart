import 'dart:io';

import 'package:path/path.dart' as p;

import '../mushaf/mushaf_index.dart';
import 'reciters.dart';

/// Where the ayahs' files are: on the reciter's server, or on the phone.
class AyahFiles {
  AyahFiles(this.root);

  /// The folder of the downloaded ones.
  final Directory root;

  static String nameOf(AyahRef ayah) =>
      '${'${ayah.surah}'.padLeft(3, '0')}${'${ayah.ayah}'.padLeft(3, '0')}.mp3';

  Directory folder(Reciter reciter) => Directory(p.join(root.path, reciter.id));

  File local(Reciter reciter, AyahRef ayah) =>
      File(p.join(folder(reciter).path, nameOf(ayah)));

  Uri remote(Reciter reciter, AyahRef ayah) => reciter.file(nameOf(ayah));

  Uri find(Reciter reciter, AyahRef ayah) {
    final file = local(reciter, ayah);
    return file.existsSync() ? file.uri : remote(reciter, ayah);
  }
}
