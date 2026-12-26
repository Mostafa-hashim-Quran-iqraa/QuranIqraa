import 'package:flutter_test/flutter_test.dart';
import 'package:quran_iqraa/audio/recitation_plan.dart';
import 'package:quran_iqraa/audio/reciters.dart';
import 'package:quran_iqraa/mushaf/mushaf_index.dart';

import 'fakes.dart';

void main() {
  final index = sampleIndex();

  List<String> steps(RepeatSettings repeat, AyahRef start) {
    final plan = repeat.plan(index, start);
    RecitationStep? step = plan.start(start);
    return [for (; step != null; step = plan.after(step)) '$step'];
  }

  test('goes on over the surahs, with the basmala between them', () {
    expect(steps(const RepeatSettings(), const AyahRef(1, 2)), [
      '1:2 (1, 1)',
      'basmala 2:1 (1, 1)', '2:1 (1, 1)', '2:2 (1, 1)', '2:3 (1, 1)', //
      '2:4 (1, 1)',
      'basmala 3:1 (1, 1)', '3:1 (1, 1)', '3:2 (1, 1)',
    ]);
  });

  test('stops after the surah when asked to', () {
    expect(steps(const RepeatSettings(goOn: false), const AyahRef(2, 3)), [
      '2:3 (1, 1)',
      '2:4 (1, 1)',
    ]);
  });

  test('repeats each ayah and the range, the basmala with the range only', () {
    expect(
      steps(
        const RepeatSettings(
          from: AyahRef(2, 1),
          to: AyahRef(2, 2),
          repeatRange: true,
          rangeTimes: 2,
          repeatAyah: true,
          ayahTimes: 2,
        ),
        const AyahRef(2, 1),
      ),
      [
        'basmala 2:1 (1, 1)', '2:1 (1, 1)', '2:1 (2, 1)', //
        '2:2 (1, 1)', '2:2 (2, 1)',
        'basmala 2:1 (1, 2)', '2:1 (1, 2)', '2:1 (2, 2)', //
        '2:2 (1, 2)', '2:2 (2, 2)',
      ],
    );
  });

  test('al-Fatiha and at-Tawbah have no basmala before them', () {
    final plan = const RepeatSettings().plan(index, const AyahRef(1, 1));
    expect(plan.start(const AyahRef(1, 1)).basmala, false);
    expect(plan.start(const AyahRef(9, 1)).basmala, false);
    expect(plan.start(const AyahRef(2, 1)).file, const AyahRef(1, 1));
  });

  test('a range that ends before it starts is not valid', () {
    expect(
      const RepeatSettings(from: AyahRef(2, 3), to: AyahRef(2, 1)).isValid,
      false,
    );
    expect(
      const RepeatSettings(from: AyahRef(2, 3), to: AyahRef(2, 3)).isValid,
      true,
    );
  });

  test('every reciter is there once', () {
    expect({for (final r in reciters) r.id}.length, reciters.length);
    expect(reciters.first.initials('محمود خليل الحصري'), 'م\u200C ح');
  });
}
