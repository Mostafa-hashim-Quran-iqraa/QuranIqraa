import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'store.dart';

class AppSettings {
  const AppSettings({
    this.theme = ThemeMode.system,
    this.language = 'ar',
    this.volumeKeys = true,
    this.keepAwake = true,
  });

  final ThemeMode theme;

  /// "ar" or "en". Arabic until the reader chooses, whatever the phone's is.
  final String language;

  /// In the Mushaf, while nothing recites.
  final bool volumeKeys;
  final bool keepAwake;
}

class AppSettingsCubit extends Cubit<AppSettings> {
  AppSettingsCubit(this._store) : super(_read(_store));

  static const _key = 'app_settings';
  final Store _store;

  static AppSettings _read(Store store) {
    final json = store.read(_key);
    if (json is! Map) return const AppSettings();
    return AppSettings(
      theme:
          ThemeMode.values.where((m) => m.name == json['theme']).firstOrNull ??
          ThemeMode.system,
      language: json['language'] == 'en' ? 'en' : 'ar',
      // Until 1.5.0 it was 'volumeKeys', off at first, and written with every
      // other choice: its "off" is not the reader's.
      volumeKeys: json['turnWithVolume'] != false,
      keepAwake: json['keepAwake'] != false,
    );
  }

  void _set(AppSettings s) {
    emit(s);
    _store.write(_key, {
      'theme': s.theme.name,
      'language': s.language,
      'turnWithVolume': s.volumeKeys,
      'keepAwake': s.keepAwake,
    });
  }

  void selectTheme(ThemeMode theme) => _set(
    AppSettings(
      theme: theme,
      language: state.language,
      volumeKeys: state.volumeKeys,
      keepAwake: state.keepAwake,
    ),
  );

  void selectLanguage(String language) => _set(
    AppSettings(
      theme: state.theme,
      language: language,
      volumeKeys: state.volumeKeys,
      keepAwake: state.keepAwake,
    ),
  );

  void turnWithVolumeKeys(bool on) => _set(
    AppSettings(
      theme: state.theme,
      language: state.language,
      volumeKeys: on,
      keepAwake: state.keepAwake,
    ),
  );

  void keepAwake(bool on) => _set(
    AppSettings(
      theme: state.theme,
      language: state.language,
      volumeKeys: state.volumeKeys,
      keepAwake: on,
    ),
  );
}
