import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../sdk/mushaf_sdk.dart';
import 'mushaf_index.dart';
import 'mushaf_search.dart';
import 'riwaya.dart';

class MushafState {
  const MushafState({
    this.index,
    this.search,
    this.preparing = false,
    this.progress,
    this.failed = false,
  });

  /// Null until the Mushaf's files are here.
  final MushafIndex? index;
  final MushafSearch? search;

  /// The first download, not a usual start.
  final bool preparing;

  /// Of that download, 0–1, or null when it is not known.
  final double? progress;
  final bool failed;
}

/// Gets the Mushaf ready, and holds its index.
class MushafCubit extends Cubit<MushafState> {
  MushafCubit(this._sdk) : super(const MushafState());

  final MushafSdk _sdk;
  Riwaya? _riwaya;
  StreamSubscription<SdkSetup>? _setup;

  /// The index stays while the other print of the same riwaya loads.
  void open(Riwaya riwaya) {
    final same = _riwaya?.numbering == riwaya.numbering && state.index != null;
    _riwaya = riwaya;
    if (same) return;
    unawaited(_setup?.cancel());
    emit(const MushafState());
    _setup = _sdk.prepare(riwaya).listen((setup) async {
      switch (setup) {
        case SdkPreparing(:final progress):
          emit(MushafState(preparing: true, progress: progress));
        case SdkFailed():
          emit(const MushafState(failed: true));
        case SdkReady():
          await _read(riwaya);
      }
    });
  }

  Future<void> _read(Riwaya riwaya) async {
    MushafState next;
    try {
      final index = await _sdk.index(riwaya);
      next = MushafState(index: index, search: MushafSearch(index));
    } on Object {
      next = const MushafState(failed: true);
    }
    if (!isClosed && _riwaya == riwaya) emit(next);
  }

  void retry() {
    if (_riwaya case final riwaya?) open(riwaya);
  }

  @override
  Future<void> close() async {
    await _setup?.cancel();
    return super.close();
  }
}
