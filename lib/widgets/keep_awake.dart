import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Keeps the screen on while anyone asks for it: a page that ends does not
/// turn it off for the one below.
abstract final class ScreenAwake {
  static final _asking = <Object>{};

  static void keep(Object who, {required bool on}) {
    final before = _asking.isNotEmpty;
    on ? _asking.add(who) : _asking.remove(who);
    if (_asking.isNotEmpty == before) return;
    unawaited(before ? WakelockPlus.disable() : WakelockPlus.enable());
  }
}

/// Around a download that is waited for: with the screen off the phone may cut
/// it.
class KeepAwake extends StatefulWidget {
  const KeepAwake({required this.child, this.on = true, super.key});

  final bool on;
  final Widget child;

  @override
  State<KeepAwake> createState() => _KeepAwakeState();
}

class _KeepAwakeState extends State<KeepAwake> {
  @override
  void initState() {
    super.initState();
    ScreenAwake.keep(this, on: widget.on);
  }

  @override
  void didUpdateWidget(KeepAwake old) {
    super.didUpdateWidget(old);
    ScreenAwake.keep(this, on: widget.on);
  }

  @override
  void dispose() {
    ScreenAwake.keep(this, on: false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
