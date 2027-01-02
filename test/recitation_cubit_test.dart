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
      ..selectReciter(reciters[2])
      ..selectSpeed(1.5);
    expect(audio.clip!.reciter, reciters[2]);
    expect(first.state.step!.ayah, const AyahRef(2, 3));
    final again = RecitationCubit(store, audio: audio, reciters: reciters);
    expect(again.state.reciter, reciters[2]);
    expect(again.state.speed, 1.5);
    await first.close();
    await again.close();
  });

  test('the chosen reciter is found when the list comes', () async {
    final store = await emptyStore({
      'recitation': '{"reciter":"warsh/warsh_yassin_al_jazaery_64kbps"}',
    });
    final c = RecitationCubit(store, audio: audio);
    expect(c.state.reciter, firstReciter);
    c.selectSpeed(1.5);
    const id = 'yassin-al-jazaery/warsh-an-nafi/murattal';
    c.update([...reciters, const Reciter(id, 'ي', 'Y', warsh: true)]);
    expect(c.state.reciter.id, id);
    expect(c.state.speed, 1.5);
    await c.close();
  });

  test('a new list does not change who is playing', () {
    cubit.playFrom(index, const AyahRef(2, 2));
    cubit.update([reciters[1]]);
    expect(cubit.state.reciter, firstReciter);
    expect(audio.opened, 1);
    cubit
      ..stop()
      ..update([reciters[1]]);
    expect(cubit.state.reciter, reciters[1]);
  });

  test('a damaged ayah is passed over, and the reader is told', () {
    cubit
      ..selectReciter(reciters[1])
      ..playFrom(index, const AyahRef(2, 2));
    expect(cubit.state.notice, null);
    audio.finishClip();
    expect(cubit.state.step!.ayah, const AyahRef(2, 4));
    expect(cubit.state.notice!.ayah, const AyahRef(2, 3));
    cubit.previousAyah();
    expect(cubit.state.step!.ayah, const AyahRef(2, 2));

    final before = cubit.state.notice;
    cubit.playFrom(index, const AyahRef(2, 3));
    expect(cubit.state.step!.ayah, const AyahRef(2, 4));
    expect(cubit.state.notice, isNot(before));

    // The last one of all, and one asked for by itself.
    final opened = audio.opened;
    cubit.playOnly(index, const AyahRef(3, 2));
    expect(audio.opened, opened);
    expect(cubit.state.step, null);
    expect(cubit.state.notice!.ayah, const AyahRef(3, 2));
  });

  test('some ayahs asked for by themselves end with the last of them', () {
    cubit.playOnly(index, const AyahRef(2, 2), to: const AyahRef(2, 3));
    expect(cubit.state.step!.ayah, const AyahRef(2, 2));
    audio.finishClip();
    expect(cubit.state.step!.ayah, const AyahRef(2, 3));
    audio.finishClip();
    expect(cubit.state.step, null);
  });

  group('a guest', () {
    const guest = Reciter('guest/hafs-an-asim/muallim', 'ضيف', 'Guest');

    test('recites one ayah, and the reader keeps the reciter', () {
      final reciter = cubit.state.reciter;
      cubit.playOnly(index, const AyahRef(2, 2), by: guest);
      expect(audio.clip!.reciter, guest);
      expect(cubit.state.reciter, reciter);
      audio.finishClip();
      expect(cubit.state.step, null);
      cubit.playFrom(index, const AyahRef(2, 2));
      expect(audio.clip!.reciter, reciter);
    });

    test('goes on after a cut with the same voice', () {
      cubit.playOnly(index, const AyahRef(2, 2), by: guest);
      audio.fail(RecitationProblem.offline);
      cubit.resume();
      expect(audio.clip!.reciter, guest);
    });

    test('does not move the place the reader stopped at', () {
      cubit.playFrom(index, const AyahRef(2, 3));
      cubit.playOnly(index, const AyahRef(1, 2), by: guest);
      expect(cubit.last, const AyahRef(2, 3));
      expect(cubit.hasPreviousAyah, false);
    });

    test('leaves with its page, and the reader\'s own playing stays', () {
      cubit.playOnly(index, const AyahRef(2, 2), by: guest);
      cubit.stopGuest();
      expect(cubit.state.step, null);
      cubit.playFrom(index, const AyahRef(2, 2));
      cubit.stopGuest();
      expect(cubit.state.step!.ayah, const AyahRef(2, 2));
    });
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

  test('the last ayah is kept, and playing goes on from it', () async {
    final store = await emptyStore();
    final before = RecitationCubit(store, audio: FakeAudio());
    expect(before.last, const AyahRef(1, 1));
    before
      ..playFrom(index, const AyahRef(2, 2))
      ..nextAyah()
      ..stop();
    await before.close();

    final after = RecitationCubit(store, audio: audio);
    expect(after.last, const AyahRef(2, 3));
    after.playLast(index);
    expect(after.state.step!.ayah, const AyahRef(2, 3));
    expect(audio.opened, 1);
    await after.close();
  });

  test('playLast goes on with a pause where it was', () {
    cubit
      ..playFrom(index, const AyahRef(2, 2))
      ..pause()
      ..playLast(index);
    expect(audio.opened, 1);
    expect(cubit.state.playing, true);
  });

  test(
    'a last ayah that is not in the Mushaf starts at its beginning',
    () async {
      final odd = RecitationCubit(
        await emptyStore({'recitation_last': '"2:999"'}),
        audio: audio,
      )..playLast(index);
      expect(odd.state.step!.ayah, const AyahRef(1, 1));
      await odd.close();
    },
  );
}
