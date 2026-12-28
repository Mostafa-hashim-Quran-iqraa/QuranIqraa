import 'dart:convert';

import 'package:flutter/services.dart';

import '../mushaf/mushaf_index.dart';
import 'phone_widgets.dart';

/// `WidgetBridge.kt` is at the other end.
class AndroidWidgets implements PhoneWidgets {
  static const _channel = MethodChannel('com.iqraa.quran/widgets');

  WidgetsSnapshot? _last;

  @override
  void listen({
    required Future<void> Function(WidgetCommand command) onCommand,
    required void Function(WidgetPlace place) onPlace,
  }) {
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        // The other end may come after the app started without it.
        case 'hello':
          if (_last case final last?) await show(last);
        case 'press':
          if (_command(call.arguments) case final command?) {
            await onCommand(command);
          }
        case 'open':
          if (_place(call.arguments) case final place?) onPlace(place);
        default:
          throw MissingPluginException();
      }
    });
  }

  @override
  Future<void> show(WidgetsSnapshot snapshot) async {
    _last = snapshot;
    try {
      await _channel.invokeMethod<void>('show', jsonEncode(snapshot.toJson()));
    } on MissingPluginException {
      // Started by the headset's button. "hello" asks for it again.
    }
  }

  static WidgetCommand? _command(Object? arguments) => switch (arguments) {
    {'kind': 'toggle'} => const TogglePlaying(),
    {'kind': 'next'} => const NextAyah(),
    {'kind': 'previous'} => const PreviousAyah(),
    {'kind': 'listen', 'ref': final ref} => switch (AyahRef.parse(ref)) {
      final ayah? => ListenTo(ayah),
      null => null,
    },
    _ => null,
  };

  /// Another app could have sent it, so nothing of it is taken as it is.
  static WidgetPlace? _place(Object? arguments) => switch (arguments) {
    {'kind': 'search'} => const OpenSearch(),
    {'kind': 'page', 'page': final int page} when page >= 1 && page <= 604 =>
      OpenPage(page),
    {'kind': 'ayah', 'ref': final ref} => switch (AyahRef.parse(ref)) {
      final ayah? => OpenAyah(ayah),
      null => null,
    },
    {'kind': 'play', 'ref': final ref} => OpenAndPlay(AyahRef.parse(ref)),
    _ => null,
  };
}
