import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;

import '../app/store.dart';
import 'reciters.dart';

class RecitersState {
  const RecitersState(this.list, {this.failed = false});

  /// Empty until the list has come once.
  final List<Reciter> list;

  /// It did not come, and there is none from before.
  final bool failed;
}

/// The list of the recitations. The server's is asked for each time the app
/// opens, and the last one that came is kept for when there is no connection.
class RecitersCubit extends Cubit<RecitersState> {
  RecitersCubit(this._store, {http.Client Function()? client})
    : _client = client ?? http.Client.new,
      super(RecitersState(_read(_kept(_store)['list'])));

  static const _key = 'reciters';

  final Store _store;
  final http.Client Function() _client;
  bool _loading = false;

  static Map<Object?, Object?> _kept(Store store) => switch (store.read(_key)) {
    final Map<Object?, Object?> kept => kept,
    _ => const {},
  };

  static List<Reciter> _read(Object? json) => [
    if (json is List) ...{for (final one in json) ?Reciter.fromJson(one)},
  ];

  Future<void> load() async {
    if (_loading || isClosed) return;
    _loading = true;
    if (state.failed) emit(RecitersState(state.list));
    final client = _client();
    try {
      final tag = state.list.isEmpty ? null : _kept(_store)['etag'];
      final response = await client
          .get(
            Uri.parse('$recitationsUrl/recitations.json'),
            headers: {if (tag is String) HttpHeaders.ifNoneMatchHeader: tag},
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode == 304) return;
      if (response.statusCode != 200) {
        throw HttpException('${response.statusCode}');
      }
      final json = jsonDecode(utf8.decode(response.bodyBytes));
      final list = _read(json);
      if (list.isEmpty) throw const FormatException('No recitations');
      _store.write(_key, {
        'etag': response.headers[HttpHeaders.etagHeader],
        'list': json,
      });
      if (!isClosed) emit(RecitersState(list));
    } on Exception {
      if (!isClosed && state.list.isEmpty) {
        emit(const RecitersState([], failed: true));
      }
    } finally {
      _loading = false;
      client.close();
    }
  }
}
