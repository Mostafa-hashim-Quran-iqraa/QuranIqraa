import 'package:flutter_test/flutter_test.dart';
import 'package:quran_iqraa/audio/recitation_audio.dart';
import 'package:quran_iqraa/audio/recitation_cubit.dart';
import 'package:quran_iqraa/audio/recitation_plan.dart';
import 'package:quran_iqraa/audio/reciters.dart';
import 'package:quran_iqraa/mushaf/mushaf_index.dart';

import 'fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final index = sampleIndex();
  late FakeAudio audio;
  late RecitationCubit cubit;

  setUp(() async {
    audio = FakeAudio();
    cubit = RecitationCubit(await emptyStore(), audio: audio);
  });
  tearDown(() => cubit.close());

  test('plays the page from its first ayah, then on to the end', () {
    cubit.play(index, 50);
    expect(cubit.state.step!.basmala, true);
    expect(cubit.state.playing, true);
    audio.finishClip();
    expect(cubit.state.step!.ayah, const AyahRef(3, 1));
    audio
      ..finishClip()
      ..finishClip();
    expect(cubit.state.step, null);
    expect(cubit.state.playing, false);
  });

  test('a pause goes on where it was; another page starts there', () {
    cubit
      ..play(index, 1)
      ..pause();
    expect(audio.playing, false);
    cubit.play(index, 1);
    expect(audio.opened, 1);
    expect(audio.playing, true);
    cubit
      ..pause()
      ..play(index, 2);
    expect(audio.opened, 2);
    expect(cubit.state.step!.ayah, const AyahRef(2, 1));
  });

  test('a problem stops with a notice, and play tries again', () {
    cubit.playFrom(index, const AyahRef(2, 2));
    audio.fail(RecitationProblem.offline);
    expect(cubit.state.playing, false);
    expect(cubit.state.notice!.ayah, const AyahRef(2, 2));
    cubit.resume();
    expect(audio.opened, 2);
    expect(audio.position, const Duration(seconds: 2));
    expect(cubit.state.playing, true);
  });

  test('a range in the wrong order is refused', () {
    expect(
      cubit.applyRepeat(
        index,
        const RepeatSettings(from: AyahRef(2, 3), to: AyahRef(2, 1)),
      ),
      false,
    );
    expect(cubit.state.repeat.hasRange, false);
  });

  test('a range moves the playing into it; an ayah outside ends it', () {
    cubit.playFrom(index, const AyahRef(1, 1));
    expect(
      cubit.applyRepeat(
        index,
        const RepeatSettings(from: AyahRef(2, 2), to: AyahRef(2, 3)),
      ),
      true,
    );
    expect(cubit.state.step!.ayah, const AyahRef(2, 2));
    cubit.playFrom(index, const AyahRef(3, 2));
    expect(cubit.state.repeat.hasRange, false);
    expect(cubit.state.step!.ayah, const AyahRef(3, 2));
  });

  test('repeat settings applied while playing count from now', () {
    cubit
      ..playFrom(index, const AyahRef(2, 2))
      ..applyRepeat(
        index,
        const RepeatSettings(repeatAyah: true, ayahTimes: 2),
      );
    expect(audio.requeued, 1);
    audio.finishClip();
    expect(cubit.state.step!.ayah, const AyahRef(2, 2));
    expect(cubit.state.step!.ayahTime, 2);
    audio.finishClip();
    expect(cubit.state.step!.ayah, const AyahRef(2, 3));
  });

  test('another reciter goes on with the same ayah, and is kept', () async {
    final store = await emptyStore();
    final first = RecitationCubit(store, audio: audio)
      ..playFrom(index, const AyahRef(2, 3))
      ..selectReciter(reciters[3])
      ..selectSpeed(1.5);
    expect(audio.clip!.reciter, reciters[3]);
    expect(first.state.step!.ayah, const AyahRef(2, 3));
    final again = RecitationCubit(store, audio: audio);
    expect(again.state.reciter, reciters[3]);
    expect(again.state.speed, 1.5);
    await first.close();
    await again.close();
  });

  test('previous goes back past where the playing began', () {
    cubit.playFrom(index, const AyahRef(2, 2));
    expect(cubit.hasPreviousAyah, true);
    cubit.previousAyah();
    expect(cubit.state.step!.ayah, const AyahRef(2, 1));
    cubit.applyRepeat(
      index,
      const RepeatSettings(from: AyahRef(2, 1), to: AyahRef(2, 2)),
    );
    expect(cubit.hasPreviousAyah, false);
  });

  test('the lock screen works the player', () {
    cubit.playFrom(index, const AyahRef(2, 2));
    audio.sent.add(RecitationCommand.next);
    expect(cubit.state.step!.ayah, const AyahRef(2, 3));
    audio.sent.add(RecitationCommand.previous);
    audio.sent.add(RecitationCommand.pause);
    expect(cubit.state.step!.ayah, const AyahRef(2, 2));
    expect(cubit.state.playing, false);
    audio.sent.add(RecitationCommand.stop);
    expect(cubit.state.step, null);
  });
}
