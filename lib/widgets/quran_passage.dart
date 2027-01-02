import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../library/adhkar.dart';
import '../mushaf/riwaya.dart';
import '../sdk/mushaf_sdk.dart';

/// For words as in Hafs, whatever the reader's riwaya is.
TextStyle hafsText(BuildContext context, double size, Color color) => TextStyle(
  fontFamily: context.read<MushafSdk>().fontFamily(Riwaya.hafs),
  fontSize: size,
  height: 2,
  color: color,
);

/// Words of the Quran, each ayah with its number when there are more than one.
class QuranPassage extends StatelessWidget {
  const QuranPassage(this.passage, {super.key});

  final Passage passage;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final style = hafsText(context, 23, c.text);
    final ayahs = passage.ayahs;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (passage.basmala case final basmala?)
          Text(
            basmala,
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.center,
            style: style,
          ),
        Text.rich(
          TextSpan(
            style: style,
            children: [
              for (final (i, text) in ayahs.indexed) ...[
                TextSpan(text: text),
                if (ayahs.length > 1)
                  TextSpan(
                    text: '\u00A0(${passage.from.ayah + i}) ',
                    style: rubik(13, color: c.gold),
                  ),
              ],
            ],
          ),
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
