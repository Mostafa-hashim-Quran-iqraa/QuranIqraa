import '../mushaf/mushaf_index.dart';

const recitationSpeeds = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];
const fewestTimes = 2;
const mostTimes = 10;

class RepeatSettings {
  const RepeatSettings({
    this.from,
    this.to,
    this.repeatRange = false,
    this.rangeTimes = 3,
    this.repeatAyah = false,
    this.ayahTimes = 3,
    this.goOn = true,
  });

  /// Both are null when there is no range.
  final AyahRef? from;
  final AyahRef? to;

  final bool repeatRange;
  final int rangeTimes;
  final bool repeatAyah;
  final int ayahTimes;

  /// Without a range: after the surah, the next ones.
  final bool goOn;

  bool get hasRange => from != null && to != null;
  bool get isValid => !hasRange || from!.compareTo(to!) <= 0;

  /// What plays from [start]: the range, or to the end of the surah or of the
  /// Mushaf. A surah that repeats does so from its first ayah that played.
  RecitationPlan plan(MushafIndex index, AyahRef start) => RecitationPlan(
    index: index,
    from: hasRange ? from! : start,
    to: hasRange
        ? to!
        : goOn && !repeatRange
        ? index.last
        : AyahRef(start.surah, index.surah(start.surah)?.ayahs.length ?? 1),
    rangeTimes: repeatRange ? rangeTimes : 1,
    ayahTimes: repeatAyah ? ayahTimes : 1,
  );

  Object get _key =>
      (from, to, repeatRange, rangeTimes, repeatAyah, ayahTimes, goOn);

  @override
  bool operator ==(Object other) =>
      other is RepeatSettings && other._key == _key;

  @override
  int get hashCode => _key.hashCode;
}

/// One playing of one ayah: which time it is for the ayah and for the range,
/// both from 1.
class RecitationStep {
  const RecitationStep(
    this.ayah, {
    this.ayahTime = 1,
    this.rangeTime = 1,
    this.basmala = false,
  });

  final AyahRef ayah;
  final int ayahTime;
  final int rangeTime;

  /// The basmala before [ayah], the first of its surah.
  final bool basmala;

  /// The ayah whose file plays.
  AyahRef get file => basmala ? const AyahRef(1, 1) : ayah;

  Object get _key => (ayah, ayahTime, rangeTime, basmala);

  @override
  bool operator ==(Object other) =>
      other is RecitationStep && other._key == _key;

  @override
  int get hashCode => _key.hashCode;

  @override
  String toString() =>
      '${basmala ? 'basmala ' : ''}$ayah ($ayahTime, $rangeTime)';
}

/// The order the ayahs play in.
class RecitationPlan {
  const RecitationPlan({
    required this.index,
    required this.from,
    required this.to,
    this.rangeTimes = 1,
    this.ayahTimes = 1,
  });

  final MushafIndex index;
  final AyahRef from;
  final AyahRef to;
  final int rangeTimes;
  final int ayahTimes;

  bool contains(AyahRef ayah) =>
      ayah.compareTo(from) >= 0 && ayah.compareTo(to) <= 0;

  /// The first step at [ayah]. The basmala is an ayah of al-Fatiha, and
  /// at-Tawbah has none.
  RecitationStep start(AyahRef ayah, {int rangeTime = 1}) => RecitationStep(
    ayah,
    rangeTime: rangeTime,
    basmala: ayah.ayah == 1 && ayah.surah != 1 && ayah.surah != 9,
  );

  /// What follows by itself; null at the end.
  RecitationStep? after(RecitationStep step) {
    if (step.basmala) {
      return RecitationStep(step.ayah, rangeTime: step.rangeTime);
    }
    if (step.ayahTime < ayahTimes) {
      return RecitationStep(
        step.ayah,
        ayahTime: step.ayahTime + 1,
        rangeTime: step.rangeTime,
      );
    }
    return nextAyah(step) ??
        (step.rangeTime < rangeTimes
            ? start(from, rangeTime: step.rangeTime + 1)
            : null);
  }

  /// Leaves the ayah's own repeats. Null at the last one.
  RecitationStep? nextAyah(RecitationStep step) =>
      _move(step, index.after(step.ayah));

  RecitationStep? previousAyah(RecitationStep step) =>
      _move(step, index.before(step.ayah));

  RecitationStep? _move(RecitationStep step, AyahRef? ayah) =>
      ayah != null && contains(ayah)
      ? start(ayah, rangeTime: step.rangeTime)
      : null;
}
