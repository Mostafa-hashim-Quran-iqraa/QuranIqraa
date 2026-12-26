import 'package:flutter_bloc/flutter_bloc.dart';

import '../app/store.dart';
import 'mushaf_settings.dart';
import 'riwaya.dart';

class MushafSettingsCubit extends Cubit<MushafSettings> {
  /// A saved riwaya that is not one of the [available] opens as Hafs.
  MushafSettingsCubit(this._store, {required Set<Riwaya> available})
    : super(_read(_store, available));

  static const _key = 'mushaf_settings';
  final Store _store;

  static MushafSettings _read(Store store, Set<Riwaya> available) {
    final saved = MushafSettings.read(store.read(_key));
    return available.contains(saved.riwaya)
        ? saved
        : saved.copyWith(riwaya: Riwaya.hafs);
  }

  void apply(MushafSettings settings) {
    emit(settings);
    _store.write(_key, settings.toJson());
  }
}
