import 'dart:convert';

import 'package:flutter/services.dart';

/// Not by `loadString`: for a file as long as these it starts an isolate, and
/// reading them is quicker than that.
Future<Object?> loadJson(String asset) async => jsonDecode(
  utf8.decode(Uint8List.sublistView(await rootBundle.load(asset))),
);
