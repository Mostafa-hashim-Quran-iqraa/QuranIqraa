import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// What is kept on the phone, as JSON.
class Store {
  const Store(this._prefs);

  final SharedPreferences _prefs;

  /// Null when there is nothing, or it cannot be read.
  Object? read(String key) {
    try {
      return switch (_prefs.get(key)) {
        final String text => jsonDecode(text),
        _ => null,
      };
    } on FormatException {
      return null;
    }
  }

  void write(String key, Object? value) {
    _prefs.setString(key, jsonEncode(value));
  }
}
