import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:quran_iqraa/audio/reciters.dart';
import 'package:quran_iqraa/audio/reciters_cubit.dart';
import 'package:quran_iqraa/mushaf/mushaf_index.dart';

import 'fakes.dart';

void main() {
  http.Response answer(Object? json, {String etag = '"1"'}) =>
      http.Response.bytes(
        utf8.encode(jsonEncode(json)),
        200,
        headers: {'etag': etag},
      );

  test('reads the list, without what it does not know', () {
    final banna = reciters[1];
    expect(banna.id, 'al-banna/hafs-an-asim/mujawwad');
    expect(banna.type, ReadingType.mujawwad);
    expect(banna.warsh, false);
    expect(banna.broken, {const AyahRef(2, 3), const AyahRef(3, 2)});
    expect(reciters[2].warsh, true);
    for (final change in [
      {'riwayah': 'shubah-an-asim'},
      {'style': 'hadr'},
      {'reciter': '../voice'},
      {'name_ar': null},
    ]) {
      expect(Reciter.fromJson({...recitations.first, ...change}), null);
    }
    expect(Reciter.fromJson('husary'), null);
  });

  test('the list is kept, and asked for again by its tag', () async {
    final store = await emptyStore();
    final c = RecitersCubit(
      store,
      client: () => MockClient((request) async {
        expect('${request.url}', '$recitationsUrl/recitations.json');
        expect(request.headers['if-none-match'], null);
        return answer(recitations);
      }),
    );
    expect(c.state.list, isEmpty);
    await c.load();
    expect(c.state.list, reciters);

    String? tag;
    var reply = http.Response('', 304);
    final again = RecitersCubit(
      store,
      client: () => MockClient((request) async {
        tag = request.headers['if-none-match'];
        return reply;
      }),
    );
    expect(again.state.list, reciters);
    await again.load();
    expect(tag, '"1"');
    expect(again.state.list, reciters);

    // Neither an error nor a page that is no list takes the kept one away.
    for (final bad in [http.Response('', 503), http.Response('<html>', 200)]) {
      reply = bad;
      await again.load();
      expect(again.state.list, reciters);
      expect(again.state.failed, false);
    }

    reply = answer([recitations.first], etag: '"2"');
    await again.load();
    expect(again.state.list, [reciters.first]);
    await again.load();
    expect(tag, '"2"');
  });

  test('without a connection the first time it fails, then tries', () async {
    var online = false;
    final c = RecitersCubit(
      await emptyStore(),
      client: () => MockClient(
        (_) async =>
            online ? answer(recitations) : throw http.ClientException('no'),
      ),
    );
    await c.load();
    expect(c.state.failed, true);
    online = true;
    await c.load();
    expect(c.state.failed, false);
    expect(c.state.list, reciters);
  });
}
