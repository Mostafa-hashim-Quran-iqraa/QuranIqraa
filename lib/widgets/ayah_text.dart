import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../mushaf/mushaf_settings_cubit.dart';
import '../sdk/mushaf_sdk.dart';

/// [ayahText] in the font that the riwaya's texts need.
TextStyle riwayaText(BuildContext context, double size, Color color) {
  final riwaya = context.watch<MushafSettingsCubit>().state.riwaya;
  final style = ayahText(size, color);
  final font = context.read<MushafSdk>().fontFamily(riwaya);
  return font == null ? style : style.copyWith(fontFamily: font);
}
