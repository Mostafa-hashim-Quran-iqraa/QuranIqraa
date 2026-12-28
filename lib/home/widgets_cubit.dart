import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'phone_widgets.dart';

class WidgetsState {
  const WidgetsState({this.settings, this.previews = const {}});

  /// Null until the phone answers.
  final WidgetsSettings? settings;

  /// The widgets as they look now.
  final Map<WidgetKind, Uint8List> previews;
}

/// The looks of the home screen widgets, and when their ayah changes.
class WidgetsCubit extends Cubit<WidgetsState> {
  WidgetsCubit(this._widgets) : super(const WidgetsState());

  final PhoneWidgets? _widgets;

  /// There are none on iOS.
  bool get available => _widgets != null;

  /// Every time the page opens: the widgets may show something else by now.
  Future<void> load() async {
    await read();
    if (isClosed) return;
    for (final kind in WidgetKind.values) {
      await _draw(kind);
    }
  }

  /// The settings, without the pictures.
  Future<void> read() async {
    final settings = await _widgets?.read();
    if (settings != null && !isClosed) _emit(settings);
  }

  Future<void> setStyle(WidgetKind kind, WidgetStyle style) async {
    final settings = state.settings;
    if (settings == null) return;
    _emit(settings.copyWith(styles: {...settings.styles, kind: style}));
    await _widgets!.setStyle(kind, style);
    await _draw(kind);
  }

  Future<void> setChange(AyahChange change) async {
    final settings = state.settings;
    if (settings == null) return;
    _emit(settings.copyWith(change: change));
    await _widgets!.setChange(change);
  }

  Future<void> add(WidgetKind kind) async => _widgets?.add(kind);

  void _emit(WidgetsSettings settings) =>
      emit(WidgetsState(settings: settings, previews: state.previews));

  Future<void> _draw(WidgetKind kind) async {
    final style = state.settings?.style(kind);
    if (style == null) return;
    final Uint8List picture;
    try {
      picture = await _widgets!.preview(kind, style);
    } on PlatformException {
      return;
    }
    // Another style may have been chosen meanwhile.
    if (isClosed || state.settings?.style(kind) != style) return;
    emit(
      WidgetsState(
        settings: state.settings,
        previews: {...state.previews, kind: picture},
      ),
    );
  }
}
