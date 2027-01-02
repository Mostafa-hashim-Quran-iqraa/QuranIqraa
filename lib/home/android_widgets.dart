import 'dart:convert';

import 'package:flutter/services.dart';

import '../library/adhkar.dart';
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

  @override
  Future<WidgetsSettings> read() async {
    final answer = await _channel.invokeMethod<String>('settings');
    final json = jsonDecode(answer!) as Map<String, dynamic>;
    final styles = json['styles'] as Map<String, dynamic>;
    return WidgetsSettings(
      styles: {
        for (final kind in WidgetKind.values)
          kind: WidgetStyle.values.byName(styles[kind.name] as String),
      },
      change: AyahChange.values.byName(json['change'] as String),
      canPin: json['canPin'] as bool,
    );
  }

  @override
  Future<void> setStyle(WidgetKind kind, WidgetStyle style) =>
      _channel.invokeMethod('style', {'kind': kind.name, 'style': style.name});

  @override
  Future<void> setChange(AyahChange change) =>
      _channel.invokeMethod('change', change.name);

  @override
  Future<void> add(WidgetKind kind) => _channel.invokeMethod('add', kind.name);

  @override
  Future<Uint8List> preview(WidgetKind kind, WidgetStyle style) async =>
      (await _channel.invokeMethod<Uint8List>('preview', {
        'kind': kind.name,
        'style': style.name,
      }))!;

  @override
  Future<LockStatus> lockStatus({bool opening = false}) async {
    final answer = await _channel.invokeMethod<String>('lock', opening);
    final json = jsonDecode(answer!) as Map<String, dynamic>;
    final settings = json['settings'] as Map<String, dynamic>;
    // As text, as `LockScreen.kt` keeps them.
    double part(String name) => double.parse(settings[name] as String);
    return LockStatus(
      on: json['on'] as bool,
      settings: LockSettings(
        background: settings['background'] as String,
        crop: LockCrop(zoom: part('zoom'), x: part('x'), y: part('y')),
        size: LockTextSize.values.byName(settings['size'] as String),
        frame: LockFrame(
          part('left'),
          part('top'),
          part('width'),
          part('height'),
        ),
      ),
      ayah: AyahRef.parse(json['ref']) ?? const AyahRef(94, 6),
      hasPhoto: json['hasPhoto'] as bool,
      fixedOnly: json['fixedOnly'] as bool,
      changedOutside: json['changedOutside'] as bool,
      aspect: (json['aspect'] as num).toDouble(),
      canTakeCurrent: json['canTakeCurrent'] as bool,
      notice: json['notice'] as bool,
      noticeForbidden: json['noticeForbidden'] as bool,
    );
  }

  @override
  Future<PhotoPick> pickPhoto() async => PhotoPick.values.byName(
    (await _channel.invokeMethod<String>('pickPhoto'))!,
  );

  @override
  Future<PhotoPick> currentPhoto({bool ask = false}) async => PhotoPick.values
      .byName((await _channel.invokeMethod<String>('currentPhoto', ask))!);

  @override
  Future<void> removePhoto() => _channel.invokeMethod('removePhoto');

  @override
  Future<Uint8List> lockPhotoFile() async =>
      (await _channel.invokeMethod<Uint8List>('lockPhoto'))!;

  @override
  Future<Uint8List> lockText(LockSettings settings, AyahRef ayah) async =>
      (await _channel.invokeMethod<Uint8List>(
        'lockText',
        _lock(settings, ayah),
      ))!;

  @override
  Future<AyahRef> anotherAyah(AyahRef after) async =>
      AyahRef.parse(
        await _channel.invokeMethod<String>('anotherAyah', '$after'),
      ) ??
      after;

  @override
  Future<LockResult> applyLock(
    LockSettings settings,
    AyahRef ayah, {
    bool agreed = false,
  }) async => LockResult.values.byName(
    (await _channel.invokeMethod<String>('applyLock', {
      ..._lock(settings, ayah),
      'agreed': '$agreed',
    }))!,
  );

  @override
  Future<LockStop> stopLock() async => LockStop.values.byName(
    (await _channel.invokeMethod<String>('stopLock'))!,
  );

  @override
  Future<bool> showNotice() async =>
      await _channel.invokeMethod<String>('showNotice') == LockResult.done.name;

  @override
  Future<void> hideNotice() => _channel.invokeMethod('hideNotice');

  @override
  Future<bool> askNotifications() async =>
      (await _channel.invokeMethod<bool>('askNotifications'))!;

  @override
  Future<AdhkarReminders> adhkarReminders() async {
    final answer = await _channel.invokeMethod<String>('adhkar');
    final json = jsonDecode(answer!) as Map<String, dynamic>;
    return AdhkarReminders(
      times: {
        for (final part in DayPart.values)
          if (json[part.name] case final int minutes) part: minutes,
      },
      allowed: json['allowed'] as bool,
    );
  }

  @override
  Future<void> setAdhkarReminder(DayPart part, int? minutes) => _channel
      .invokeMethod('setAdhkar', {'part': part.name, 'minutes': minutes});

  @override
  Future<void> openNotificationSettings() =>
      _channel.invokeMethod('notificationSettings');

  static Map<String, String> _lock(LockSettings settings, AyahRef ayah) => {
    'ref': '$ayah',
    'background': settings.background,
    'zoom': '${settings.crop.zoom}',
    'x': '${settings.crop.x}',
    'y': '${settings.crop.y}',
    'size': settings.size.name,
    'left': '${settings.frame.left}',
    'top': '${settings.frame.top}',
    'width': '${settings.frame.width}',
    'height': '${settings.frame.height}',
  };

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
    {'kind': 'adhkar'} => const OpenAdhkar(),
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
