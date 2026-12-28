import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../mushaf/mushaf_settings_cubit.dart';
import '../sdk/mushaf_sdk.dart';

/// For the words of the Quran, in the riwaya's font.
TextStyle riwayaText(BuildContext context, double size, Color color) {
  final riwaya = context.watch<MushafSettingsCubit>().state.riwaya;
  return TextStyle(
    fontFamily: context.read<MushafSdk>().fontFamily(riwaya),
    fontSize: size,
    height: 1.9,
    color: color,
  );
}
