import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:record/record.dart';

import '../mushaf/mushaf_index.dart';
import 'phoneme_index.dart';
import 'recitation_follower.dart';
import 'recitation_model.dart';
import 'voice_model_cubit.dart';

sealed class VoiceEvent {
  const VoiceEvent();
}

/// The microphone is open.
final class VoiceListening extends VoiceEvent {
  const VoiceListening();
}

/// Where the recitation is, as far as it has come. [last] after the end.
final class VoiceHeard extends VoiceEvent {
  const VoiceHeard(this.matches, {this.last = false});

  final VoiceMatches matches;
  final bool last;
}

/// The words that were read since the last one, and the one being read.
final class VoiceFollowed extends VoiceEvent {
  const VoiceFollowed(this.step, {this.last = false});

  final FollowedStep step;
  final bool last;
}

final class VoiceFailed extends VoiceEvent {
  const VoiceFailed(this.problem);

  final VoiceProblem problem;
}

enum VoiceProblem {
  /// The reader did not allow the microphone.
  notAllowed,

  /// The microphone did not open: a call, or another app has it.
  microphone,

  /// The model's files do not open.
  model,
}

/// Listens to a recitation, and finds it in the Mushaf or follows it there.
abstract interface class VoiceEar {
  /// Stopping the listening to it closes the microphone.
  Stream<VoiceEvent> listen(VoiceModelFiles model);

  /// As [listen], for a reader who starts at [from] or after it.
  Stream<VoiceEvent> follow(VoiceModelFiles model, AyahRef from);

  /// The reader who is followed has gone to [from].
  void followFrom(AyahRef from);

  /// The recitation is over: the last [VoiceHeard] or [VoiceFollowed] comes,
  /// and the stream ends.
  Future<void> finish();
}

/// With the phone's microphone and the model on the phone. Nothing that is
/// heard is kept or sent.
class PhoneVoiceEar implements VoiceEar {
  AudioRecorder? _recorder;
  _Reader? _reader;

  @override
  Stream<VoiceEvent> listen(VoiceModelFiles model) => _open(model, null);

  @override
  Stream<VoiceEvent> follow(VoiceModelFiles model, AyahRef from) =>
      _open(model, from);

  @override
  void followFrom(AyahRef from) => _reader?.followFrom(from);

  Stream<VoiceEvent> _open(VoiceModelFiles model, AyahRef? from) {
    late final StreamController<VoiceEvent> events;
    final recorder = AudioRecorder();
    _Reader? reader;
    StreamSubscription<Uint8List>? sound;
    var over = false;

    Future<void> close() async {
      if (over) return;
      over = true;
      if (_recorder == recorder) {
        _recorder = null;
        _reader = null;
      }
      await sound?.cancel();
      await recorder.dispose();
      reader?.close();
    }

    Future<void> fail(VoiceProblem problem) async {
      if (over) return;
      events.add(VoiceFailed(problem));
      await close();
      await events.close();
    }

    Future<void> start() async {
      try {
        if (!await recorder.hasPermission()) {
          return await fail(VoiceProblem.notAllowed);
        }
      } on PlatformException {
        return await fail(VoiceProblem.notAllowed);
      }
      try {
        final opened = await _Reader.open(
          model,
          await rootBundle.loadString('assets/voice/hafs.txt', cache: false),
          from: from,
          onEvent: (event, last) async {
            if (over) return;
            events.add(event);
            if (last) {
              await close();
              await events.close();
            }
          },
          onError: () => fail(VoiceProblem.model),
        );
        if (over) return opened.close();
        reader = opened;
      } on Object {
        return await fail(VoiceProblem.model);
      }
      try {
        final stream = await recorder.startStream(
          const RecordConfig(
            encoder: AudioEncoder.pcm16bits,
            sampleRate: RecitationModel.rate,
            numChannels: 1,
          ),
        );
        if (over) return;
        _recorder = recorder;
        _reader = reader;
        sound = stream.listen(
          reader!.add,
          onError: (_) => fail(VoiceProblem.microphone),
        );
        events.add(const VoiceListening());
      } on Exception {
        return await fail(VoiceProblem.microphone);
      }
    }

    events = StreamController(onListen: start, onCancel: close);
    return events.stream;
  }

  @override
  Future<void> finish() async {
    final reader = _reader;
    await _recorder?.stop();
    reader?.finish();
  }
}

typedef _Start = ({
  SendPort port,
  String spectrum,
  String reader,
  String index,
  AyahRef? from,
});

/// What the isolate tells, and whether it is the last.
typedef _Told = (VoiceEvent, bool);

/// The model, away from the screen's isolate.
class _Reader {
  _Reader._(this._port, this._events);

  final SendPort _port;
  final ReceivePort _events;

  static Future<_Reader> open(
    VoiceModelFiles model,
    String index, {
    required AyahRef? from,
    required void Function(VoiceEvent event, bool last) onEvent,
    required void Function() onError,
  }) async {
    final events = ReceivePort();
    final ready = Completer<SendPort>();
    events.listen((message) {
      switch (message) {
        case final SendPort port:
          ready.complete(port);
        case final _Told told:
          onEvent(told.$1, told.$2);
        default:
          // What an isolate sends of an error that it did not catch.
          ready.isCompleted
              ? onError()
              : ready.completeError(StateError('$message'));
      }
    });
    final isolate = await Isolate.spawn(_run, (
      port: events.sendPort,
      spectrum: model.spectrum.path,
      reader: model.reader.path,
      index: index,
      from: from,
    ), onError: events.sendPort);
    try {
      return _Reader._(await ready.future, events);
    } on Object {
      events.close();
      isolate.kill();
      rethrow;
    }
  }

  static void _run(_Start start) {
    final index = PhonemeIndex.parse(start.index);
    final model = RecitationModel(
      spectrum: File(start.spectrum),
      reader: File(start.reader),
    );
    final follower = switch (start.from) {
      null => null,
      final from => RecitationFollower(index)..start(from),
    };
    void tell({bool last = false}) {
      final VoiceEvent event;
      if (follower == null) {
        event = VoiceHeard(index.find(model.heard), last: last);
      } else {
        final step = follower.add(model.sounds);
        event = VoiceFollowed(
          last ? step.and(follower.finish()) : step,
          last: last,
        );
      }
      start.port.send((event, last));
    }

    final commands = ReceivePort();
    start.port.send(commands.sendPort);
    commands.listen((message) {
      switch (message) {
        case final Uint8List pcm:
          if (model.add(pcm)) tell();
        case final AyahRef from when follower != null:
          final step = follower.add(model.sounds).and(follower.finish());
          start.port.send((
            VoiceFollowed(FollowedStep(read: step.read)),
            false,
          ));
          follower.start(from, heard: model.sounds.length);
        case true:
          model.finish();
          tell(last: true);
        case false:
          model.close();
          commands.close();
      }
    });
  }

  void add(Uint8List pcm) => _port.send(pcm);

  void followFrom(AyahRef from) => _port.send(from);

  void finish() => _port.send(true);

  /// The isolate ends by itself when it has closed the model.
  void close() {
    _port.send(false);
    _events.close();
  }
}
