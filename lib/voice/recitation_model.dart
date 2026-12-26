import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_litert/flutter_litert.dart';

import 'phoneme_index.dart';

/// Writes the sounds of a recitation as it goes on.
///
/// Two models: one makes the sound's spectrum, and the other reads it in steps
/// of about half a second, each with what it kept ("caches") from the last.
/// The numbers below are how they were exported.
class RecitationModel {
  RecitationModel({required File spectrum, required File reader})
    : _spectrum = Interpreter.fromFile(
        spectrum,
        options: InterpreterOptions()..threads = 1,
      ),
      _reader = Interpreter.fromFile(
        reader,
        options: InterpreterOptions()..threads = 2,
      ) {
    _spectrum.allocateTensors();
    _reader.allocateTensors();
    reset();
  }

  /// Samples in a second.
  static const rate = 16000;

  static const _chunk = 8560;
  static const _chunkStep = 8320;
  static const _pad = 120;
  static const _bands = 80;
  static const _chunkFrames = 55;
  static const _stepFrames = 57;
  static const _outFrames = 13;
  static const _sounds = 44;

  /// Which of the reader's outputs has the sounds, and the first cache.
  static const _soundsOut = 4;
  static const _cachesOut = 12;
  static const _caches = 3;

  final Interpreter _spectrum;
  final Interpreter _reader;

  /// What was heard so far, as in [phonemes].
  final heard = <int>[];

  /// The same, with when and how surely each was heard.
  final sounds = <HeardSound>[];

  /// The samples and the spectrum still needed, and how many went before.
  var _samples = <double>[];
  var _samplesGone = 0;
  var _frames = <Float32List>[];
  var _framesGone = 0;

  late List<Uint8List> _kept;
  int _chunks = 0;
  int _steps = 0;
  int _last = 0;

  void reset() {
    heard.clear();
    sounds.clear();
    _samples = [];
    _samplesGone = 0;
    _frames = [];
    _framesGone = 0;
    _chunks = 0;
    _steps = 0;
    _last = 0;
    _kept = [
      for (var i = 1; i <= _caches; i++)
        Uint8List(_reader.getInputTensor(i).numBytes()),
    ];
  }

  int get _sampleCount => _samplesGone + _samples.length;
  int get _frameCount => _framesGone + _frames.length;
  int get _stepStart => _steps == 0 ? 0 : 44 + 52 * (_steps - 1);

  /// Adds 16-bit samples. True when there is something new to read in [heard].
  bool add(Uint8List pcm) {
    final data = ByteData.sublistView(pcm);
    for (var i = 0; i + 1 < pcm.length; i += 2) {
      _samples.add(data.getInt16(i, Endian.little) / 32768);
    }
    final steps = _steps;
    while (_sampleCount > _chunks * _chunkStep + _chunk) {
      _readChunk();
    }
    while (_stepStart + (_steps == 0 ? 49 : _stepFrames) <= _frameCount) {
      _step();
    }
    return _steps != steps;
  }

  /// The recitation is over: reads what is left.
  void finish() {
    final chunks = max(1, (_sampleCount - _chunk) ~/ _chunkStep + 2);
    while (_chunks < chunks) {
      _readChunk(last: _chunks == chunks - 1);
    }
    final frames = (_sampleCount + _pad) ~/ 160 + 1;
    if (_frameCount > frames) _frames.length = max(0, frames - _framesGone);
    while (_stepStart < _frameCount) {
      _step();
    }
  }

  void _readChunk({bool last = false}) {
    final start = _chunks * _chunkStep - _samplesGone;
    final input = Float32List(_chunk + _pad);
    for (var i = 0; i < _chunk && start + i < _samples.length; i++) {
      input[_pad + i] = _samples[start + i];
    }
    for (final tensor in _spectrum.getInputTensors()) {
      tensor.data = tensor.shape.length == 2
          ? input.buffer.asUint8List()
          : tensor.numBytes() == 8
          ? (Int64List(1)..[0] = input.length).buffer.asUint8List()
          : (Int32List(1)..[0] = input.length).buffer.asUint8List();
    }
    _spectrum.invoke();
    final out = Uint8List.fromList(
      _spectrum.getOutputTensors().firstWhere((t) => t.shape.length == 3).data,
    ).buffer.asFloat32List();
    final to = last && _chunks > 0 ? _chunkFrames : _chunkFrames - 1;
    for (var f = _chunks == 0 ? 0 : 2; f < to; f++) {
      final frame = Float32List(_bands);
      for (var b = 0; b < _bands; b++) {
        frame[b] = out[b * _chunkFrames + f];
      }
      _frames.add(frame);
    }
    _chunks++;
    final done = min(_chunks * _chunkStep - _samplesGone, _samples.length);
    _samples = _samples.sublist(done);
    _samplesGone += done;
  }

  void _step() {
    final empty = _steps == 0 ? 8 : 0;
    final start = _stepStart - _framesGone;
    final input = Float32List(_bands * _stepFrames);
    for (var f = empty; f < _stepFrames; f++) {
      final from = start + f - empty;
      if (from >= _frames.length) break;
      for (var b = 0; b < _bands; b++) {
        input[b * _stepFrames + f] = _frames[from][b];
      }
    }
    _reader.getInputTensor(0).data = input.buffer.asUint8List();
    for (var i = 0; i < _caches; i++) {
      _reader.getInputTensor(i + 1).data = _kept[i];
    }
    _reader.invoke();
    for (var i = 0; i < _caches; i++) {
      _kept[i] = Uint8List.fromList(
        _reader.getOutputTensor(_cachesOut + i).data,
      );
    }
    final scores = Uint8List.fromList(_reader.getOutputTensor(_soundsOut).data)
        .buffer
        .asFloat32List();
    for (var f = 0; f < _outFrames; f++) {
      var best = 0;
      for (var s = 1; s < _sounds; s++) {
        if (scores[f * _sounds + s] > scores[f * _sounds + best]) best = s;
      }
      // Each sound lasts for many frames, with silence between two alike.
      if (best > 1) {
        final certainty = _certainty(scores, f * _sounds, best);
        if (best != _last) {
          heard.add(best);
          sounds.add(HeardSound(best, _steps * _outFrames + f, certainty));
        } else if (certainty > sounds.last.certainty) {
          sounds.last.certainty = certainty;
        }
      }
      _last = best;
    }
    _steps++;
    final done = min(_stepStart - _framesGone, _frames.length);
    _frames = _frames.sublist(done);
    _framesGone += done;
  }

  /// The part of [best] in all that the sound may be.
  static double _certainty(Float32List scores, int from, int best) {
    var all = 0.0;
    for (var s = 0; s < _sounds; s++) {
      all += exp(scores[from + s] - scores[from + best]);
    }
    return 1 / all;
  }

  void close() {
    _spectrum.close();
    _reader.close();
  }
}
