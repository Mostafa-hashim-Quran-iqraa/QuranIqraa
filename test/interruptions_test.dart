import 'package:flutter_test/flutter_test.dart';
import 'package:audio_session/audio_session.dart';
import 'package:quran_iqraa/audio/interruptions.dart';

void main() {
  late DateTime now;
  late Interruptions interruptions;

  InterruptionAnswer begin(AudioInterruptionType type, {bool playing = true}) =>
      interruptions.on(AudioInterruptionEvent(true, type), playing: playing);
  InterruptionAnswer end(AudioInterruptionType type) =>
      interruptions.on(AudioInterruptionEvent(false, type), playing: false);

  setUp(() {
    now = DateTime(2026);
    interruptions = Interruptions(now: () => now);
  });

  test('Android is not told to pause for the sound of a notification', () {
    expect(recitationSession.androidWillPauseWhenDucked, false);
  });

  test('a sound that may play over it only lowers it', () {
    expect(begin(AudioInterruptionType.duck), InterruptionAnswer.lower);
    expect(end(AudioInterruptionType.duck), InterruptionAnswer.restore);
  });

  test('a short sound that wants silence pauses it, and it goes on', () {
    expect(begin(AudioInterruptionType.pause), InterruptionAnswer.pause);
    now = now.add(const Duration(seconds: 4));
    expect(end(AudioInterruptionType.pause), InterruptionAnswer.resume);
    // Once.
    expect(end(AudioInterruptionType.pause), InterruptionAnswer.restore);
  });

  test('after a call it stays paused', () {
    begin(AudioInterruptionType.pause);
    now = now.add(const Duration(minutes: 2));
    expect(end(AudioInterruptionType.pause), InterruptionAnswer.restore);
  });

  test('another app that plays from now on stops it', () {
    begin(AudioInterruptionType.pause);
    expect(begin(AudioInterruptionType.unknown), InterruptionAnswer.pause);
    expect(end(AudioInterruptionType.pause), InterruptionAnswer.restore);
  });

  test('what was paused before the sound stays paused', () {
    begin(AudioInterruptionType.pause, playing: false);
    expect(end(AudioInterruptionType.pause), InterruptionAnswer.restore);
  });

  test('a second sound before the first ended keeps the first in mind', () {
    begin(AudioInterruptionType.pause);
    begin(AudioInterruptionType.pause, playing: false);
    now = now.add(const Duration(seconds: 5));
    expect(end(AudioInterruptionType.pause), InterruptionAnswer.resume);
  });

  test('the reader who paused or stopped meanwhile is obeyed', () {
    begin(AudioInterruptionType.pause);
    interruptions.forget();
    expect(end(AudioInterruptionType.pause), InterruptionAnswer.restore);
  });
}
