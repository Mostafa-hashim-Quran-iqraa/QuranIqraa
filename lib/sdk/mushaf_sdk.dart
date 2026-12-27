import 'package:material_ui/material_ui.dart';

import '../mushaf/mushaf_index.dart';
import '../mushaf/mushaf_settings.dart';
import '../mushaf/riwaya.dart';

/// Getting the Mushaf's files the first time.
sealed class SdkSetup {
  const SdkSetup();
}

final class SdkPreparing extends SdkSetup {
  const SdkPreparing([this.progress]);

  /// 0–1, or null when it is not known.
  final double? progress;
}

final class SdkReady extends SdkSetup {
  const SdkReady();
}

/// Most often there is no connection.
final class SdkFailed extends SdkSetup {
  const SdkFailed();
}

/// Turns the pages from outside.
abstract interface class MushafTurner {
  void goTo(int page);

  void dispose();
}

/// An ayah that was pressed for long, the word of it, and where that is on the
/// screen. The word is null when it was the ayah's number.
typedef AyahPressed = void Function(AyahRef ayah, WordRef? word, Rect place);

/// All the app asks of the Mushaf SDK. Screens never use the SDK itself.
abstract interface class MushafSdk {
  /// The Mushafs that this version of the SDK draws.
  Set<Riwaya> get available;

  /// Whether it draws [SuraFrame] and [PageBorder].
  bool get supportsFrames;

  /// The font that the texts of [riwaya] need, in the app's own lists too; null
  /// when they are written in the usual one.
  String? fontFamily(Riwaya riwaya);

  Stream<SdkSetup> prepare(Riwaya riwaya);

  Future<MushafIndex> index(Riwaya riwaya);

  /// The words of a page in order, without the ayahs' numbers.
  Future<List<WordRef>> words(Riwaya riwaya, int page);

  MushafTurner turner();

  /// The pages, [page] first. [highlighted] is the ayah that is recited.
  /// The words of [mistakes], by [WordRef.location], are in their own colour. A
  /// tap on one of them calls [onMistake], and [onTap] any other.
  /// The words of [hidden], by the same, are not drawn, and the one [reading]
  /// is marked and kept in sight.
  /// [status] is where the loading and its failure show.
  Widget pages({
    Key? key,
    required MushafSettings settings,
    required int page,
    MushafTurner? turner,
    AyahRef? highlighted,
    List<AyahRef> bookmarks,
    Set<String> mistakes,
    Set<String> hidden,
    String? reading,
    ValueChanged<int>? onPage,
    VoidCallback? onTap,
    AyahPressed? onAyahPressed,
    ValueChanged<WordRef>? onMistake,
    Alignment status,
  });
}
