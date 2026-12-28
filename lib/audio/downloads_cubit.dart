import 'dart:async';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;

import '../app/downloading.dart';
import '../mushaf/mushaf_index.dart';
import 'ayah_files.dart';
import 'reciters.dart';

typedef SurahKey = (Reciter reciter, int surah);

class DownloadsState {
  const DownloadsState({
    this.done = const {},
    this.running = const {},
    this.failed,
  });

  final Set<SurahKey> done;

  /// How much of each surah is there, 0–1. The later ones wait at 0.
  final Map<SurahKey, double> running;

  /// The last one that did not finish: a new object each time.
  final FailedDownload? failed;

  DownloadsState copyWith({
    Set<SurahKey>? done,
    Map<SurahKey, double>? running,
    FailedDownload? failed,
  }) => DownloadsState(
    done: done ?? this.done,
    running: running ?? this.running,
    failed: failed ?? this.failed,
  );
}

class FailedDownload {
  FailedDownload(this.key);

  final SurahKey key;
}

/// Downloads surahs, one after the other. A file gets its name only when all
/// of it is there.
class DownloadsCubit extends Cubit<DownloadsState> {
  DownloadsCubit(
    this._files, {
    http.Client Function()? client,
    this._delays = retryDelays,
  }) : _client = client ?? http.Client.new,
       super(const DownloadsState());

  static const _atOnce = 4;

  final AyahFiles _files;
  final http.Client Function() _client;
  final List<Duration> _delays;

  /// Those that ended before their time, and nobody cancelled.
  final _cut = <SurahKey, Surah>{};
  Future<void> _queue = Future.value();

  /// Finds which surahs of [reciter] are on the phone.
  Future<void> look(Reciter reciter, MushafIndex index) async {
    final folder = _files.folder(reciter);
    final names = <String>{
      if (await folder.exists())
        await for (final f in folder.list()) f.uri.pathSegments.last,
    };
    if (isClosed) return;
    emit(
      state.copyWith(
        done: {
          for (final key in state.done)
            if (key.$1 != reciter) key,
          for (final s in index.surahs)
            if (_ayahs(
              reciter,
              s,
            ).every((a) => names.contains(AyahFiles.nameOf(a))))
              (reciter, s.number),
        },
      ),
    );
  }

  /// With the basmala that plays before it, and without the damaged ones.
  static Set<AyahRef> _ayahs(Reciter reciter, Surah surah) => {
    const AyahRef(1, 1),
    for (final a in surah.ayahs) a.ref,
  }.difference(reciter.broken);

  Future<void> download(Reciter reciter, Surah surah) {
    final key = (reciter, surah.number);
    if (state.running.containsKey(key) || state.done.contains(key)) {
      return Future.value();
    }
    _cut.remove(key);
    emit(state.copyWith(running: {...state.running, key: 0}));
    return _queue = _queue.then((_) => _run(key, surah));
  }

  /// The downloads that were cut, again. The ayahs that came are kept.
  void goOn() {
    for (final MapEntry(key: (reciter, _), value: surah) in {..._cut}.entries) {
      unawaited(download(reciter, surah));
    }
  }

  void cancel(Reciter reciter, int surah) => emit(
    state.copyWith(running: {...state.running}..remove((reciter, surah))),
  );

  Future<void> _run(SurahKey key, Surah surah) async {
    bool wanted() => !isClosed && state.running.containsKey(key);
    if (!wanted()) return;
    final client = _client();
    final ayahs = _ayahs(key.$1, surah).toList();
    var next = 0;
    var finished = 0;
    var broken = false;
    var refused = false;
    Future<void> worker() async {
      while (next < ayahs.length && !broken && wanted()) {
        final ayah = ayahs[next++];
        try {
          await keepTrying(
            () => _get(client, key.$1, ayah),
            wanted: () => wanted() && !broken,
            delays: _delays,
          );
        } on Exception catch (e) {
          refused = refused || e is Refused;
          broken = true;
          return;
        }
        finished++;
        if (wanted()) {
          emit(
            state.copyWith(
              running: {...state.running, key: finished / ayahs.length},
            ),
          );
        }
      }
    }

    await Future.wait([for (var i = 0; i < _atOnce; i++) worker()]);
    client.close();
    if (!wanted()) return;
    if (broken && !refused) _cut[key] = surah;
    emit(
      state.copyWith(
        running: {...state.running}..remove(key),
        done: broken ? null : {...state.done, key},
        failed: broken ? FailedDownload(key) : null,
      ),
    );
  }

  Future<void> _get(http.Client client, Reciter reciter, AyahRef ayah) async {
    final file = _files.local(reciter, ayah);
    if (await file.exists()) return;
    final response = await client
        .get(_files.remote(reciter, ayah))
        .timeout(const Duration(seconds: 60));
    final status = response.statusCode;
    if (status >= 400 && status < 500 && status != 408 && status != 429) {
      throw Refused(status);
    }
    if (status != 200 || response.bodyBytes.isEmpty) {
      throw HttpException('$status');
    }
    await file.parent.create(recursive: true);
    final part = File('${file.path}.part');
    await part.writeAsBytes(response.bodyBytes);
    await part.rename(file.path);
  }

  Future<void> delete(Reciter reciter, Surah surah) async {
    for (final a in surah.ayahs) {
      // The other surahs' basmala.
      if (a.ref == const AyahRef(1, 1)) continue;
      final file = _files.local(reciter, a.ref);
      if (await file.exists()) await file.delete();
    }
    if (isClosed) return;
    emit(
      state.copyWith(done: {...state.done}..remove((reciter, surah.number))),
    );
  }
}
