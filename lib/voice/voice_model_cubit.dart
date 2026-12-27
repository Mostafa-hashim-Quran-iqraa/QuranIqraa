import 'dart:async';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import '../app/downloading.dart';
import '../app/store.dart';

/// Where the model is downloaded from. To serve it from the company's server,
/// put the two files there and change this: the folder, with a / at the end.
const voiceModelUrl =
    'https://huggingface.co/obadx/muaalem-fastconformer-base-v1/resolve/'
    '6fe7b3ad531f202e5e0f828277fa24b67d061e08/';

class VoiceFile {
  const VoiceFile(this.name, this.bytes);

  final String name;

  /// Its exact size: anything else is not the whole file.
  final int bytes;
}

const _spectrum = VoiceFile(
  'fastconformer_streaming_processor_f32.tflite',
  1187284,
);
const _reader = VoiceFile('fastconformer_streaming_int8.tflite', 120192384);

/// The model on the phone.
class VoiceModelFiles {
  const VoiceModelFiles({required this.spectrum, required this.reader});

  final File spectrum;
  final File reader;
}

sealed class VoiceModelStatus {
  const VoiceModelStatus();
}

final class VoiceModelMissing extends VoiceModelStatus {
  const VoiceModelMissing({this.failed = false});

  /// The download did not finish. It goes on from where it stopped.
  final bool failed;
}

final class VoiceModelDownloading extends VoiceModelStatus {
  const VoiceModelDownloading(this.progress);

  /// 0–1.
  final double progress;
}

final class VoiceModelReady extends VoiceModelStatus {
  const VoiceModelReady(this.files);

  final VoiceModelFiles files;
}

class VoiceModelState {
  const VoiceModelState({required this.status, required this.noticeSeen});

  final VoiceModelStatus status;

  /// The model's licence asks for its notice before the first use.
  final bool noticeSeen;
}

/// Gets the model that understands recitation. The app comes without it, as it
/// is larger than all the rest.
class VoiceModelCubit extends Cubit<VoiceModelState> {
  VoiceModelCubit(
    this._store,
    this._folder, {
    http.Client Function()? client,
    this._files = const [_spectrum, _reader],
    this._delays = retryDelays,
  }) : _client = client ?? http.Client.new,
       super(
         VoiceModelState(
           status: const VoiceModelMissing(),
           noticeSeen: _store.read(_noticeKey) == true,
         ),
       ) {
    if (_files.every((f) => _whole(_local(f), f))) _set(_ready);
  }

  static const _noticeKey = 'voice_notice';

  final Store _store;
  final Directory _folder;
  final http.Client Function() _client;
  final List<Duration> _delays;

  /// The spectrum, then the reader.
  final List<VoiceFile> _files;

  http.Client? _running;

  /// The last download ended before its time, and nobody cancelled it.
  bool _cut = false;

  /// One download writes at a time: a cancelled one ends before the next.
  Future<void> _work = Future.value();

  int get bytes => _files.fold(0, (sum, f) => sum + f.bytes);

  File _local(VoiceFile file) => File(p.join(_folder.path, file.name));

  File _part(VoiceFile file) => File('${_local(file).path}.part');

  static Future<int> _lengthOf(File file) async =>
      await file.exists() ? await file.length() : 0;

  static bool _whole(File file, VoiceFile wanted) =>
      file.existsSync() && file.lengthSync() == wanted.bytes;

  VoiceModelReady get _ready => VoiceModelReady(
    VoiceModelFiles(spectrum: _local(_files[0]), reader: _local(_files[1])),
  );

  void _set(VoiceModelStatus status) =>
      emit(VoiceModelState(status: status, noticeSeen: state.noticeSeen));

  void acceptNotice() {
    _store.write(_noticeKey, true);
    emit(VoiceModelState(status: state.status, noticeSeen: true));
  }

  Future<void> download() {
    if (_running != null || state.status is VoiceModelReady) return _work;
    final client = _running = _client();
    _cut = false;
    _set(const VoiceModelDownloading(0));
    return _work = _work.then((_) => _download(client));
  }

  Future<void> _download(http.Client client) async {
    try {
      await _folder.create(recursive: true);
      var before = 0;
      for (final file in _files) {
        await keepTrying(
          () => _get(client, file, before),
          wanted: () => _running == client && !isClosed,
          delays: _delays,
          size: () => _lengthOf(_part(file)),
        );
        before += file.bytes;
      }
      if (_running == client && !isClosed) _set(_ready);
    } on Exception {
      if (_running == client && !isClosed) {
        _cut = true;
        _set(const VoiceModelMissing(failed: true));
      }
    } finally {
      client.close();
      if (_running == client) _running = null;
    }
  }

  /// The download again, if it was cut.
  Future<void> goOn() async {
    if (_cut) await download();
  }

  /// What is here stays for the next time.
  void cancel() {
    final client = _running;
    if (client == null) return;
    _running = null;
    client.close();
    _set(const VoiceModelMissing());
  }

  Future<void> _get(http.Client client, VoiceFile file, int before) async {
    final local = _local(file);
    if (_whole(local, file)) return;
    final part = _part(file);
    var have = await _lengthOf(part);
    if (have > file.bytes) have = 0;
    if (have < file.bytes) {
      final request = http.Request('GET', Uri.parse(voiceModelUrl + file.name));
      if (have > 0) request.headers['Range'] = 'bytes=$have-';
      final response = await client
          .send(request)
          .timeout(const Duration(seconds: 30));
      if (response.statusCode == 200) {
        have = 0;
      } else if (response.statusCode != 206) {
        final status = response.statusCode;
        throw status < 500 && status != 408 && status != 429
            ? Refused(status)
            : HttpException('$status');
      }
      final sink = part.openWrite(
        mode: have == 0 ? FileMode.writeOnly : FileMode.writeOnlyAppend,
      );
      var shown = 0.0;
      try {
        await for (final bytes in response.stream.timeout(
          const Duration(seconds: 20),
        )) {
          if (_running != client) throw const HttpException('cancelled');
          sink.add(bytes);
          have += bytes.length;
          final progress = (before + have) / this.bytes;
          if (progress - shown >= 0.005) {
            _set(VoiceModelDownloading(shown = progress));
          }
        }
        await sink.flush();
      } finally {
        await sink.close();
      }
    }
    if (await part.length() != file.bytes) {
      // Longer than the file is broken; shorter goes on the next time.
      if (await part.length() > file.bytes) await part.delete();
      throw const HttpException('not whole');
    }
    await part.rename(local.path);
  }

  /// The files do not open: gets them anew.
  Future<void> discard() async {
    for (final file in _files) {
      final local = _local(file);
      if (await local.exists()) await local.delete();
    }
    if (!isClosed) _set(const VoiceModelMissing(failed: true));
  }

  @override
  Future<void> close() {
    _running?.close();
    _running = null;
    return super.close();
  }
}
