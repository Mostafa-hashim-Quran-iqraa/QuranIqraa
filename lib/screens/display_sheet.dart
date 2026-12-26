import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../mushaf/mushaf_settings.dart';
import '../mushaf/mushaf_settings_cubit.dart';
import '../widgets/app_sheet.dart';
import '../widgets/controls.dart';

/// "عرض": the font's size and the page's light, seen at once on the page
/// behind.
Future<void> showDisplaySheet(
  BuildContext context, {
  required VoidCallback onMore,
}) => showAppSheet<void>(
  context,
  title: S.of(context).display,
  overMushaf: true,
  clear: true,
  builder: (context) {
    final s = S.of(context);
    final c = context.palette;
    final cubit = context.watch<MushafSettingsCubit>();
    final settings = cubit.state;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Segments(
            values: const [false, true],
            selected: settings.night,
            label: (night) => night ? s.dark : s.light,
            icon: (night) =>
                night ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
            onSelected: (night) => cubit.apply(settings.copyWith(night: night)),
          ),
          const SizedBox(height: 16),
          FontSizeControl(
            step: settings.fontStep,
            onChanged: (step) => cubit.apply(settings.copyWith(fontStep: step)),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              onMore();
            },
            icon: Icon(Icons.palette_outlined, color: c.primary),
            label: Text(s.allMushafSettings),
          ),
        ],
      ),
    );
  },
);

class FontSizeControl extends StatelessWidget {
  const FontSizeControl({
    required this.step,
    required this.onChanged,
    super.key,
  });

  final int step;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    Widget button(String label, double size, int next) => IconButton(
      tooltip: label,
      onPressed: next < 0 || next > largestFontStep
          ? null
          : () => onChanged(next),
      style: IconButton.styleFrom(
        backgroundColor: c.primarySoft,
        disabledBackgroundColor: c.field,
        fixedSize: const Size.square(44),
      ),
      icon: Text(
        s.isArabic ? 'ع' : 'A',
        textScaler: TextScaler.noScaling,
        style: rubik(
          size,
          weight: 600,
          height: 1,
          color: next < 0 || next > largestFontStep ? c.textFaint : c.primary,
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                s.fontSize,
                style: rubik(14, weight: 600, color: c.textSoft),
              ),
            ),
            Text(
              '${100 + step * 25}%',
              style: rubik(14, weight: 600, color: c.primary),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            button(s.smaller, 15, step - 1),
            Expanded(
              child: Slider(
                value: step.toDouble(),
                max: largestFontStep.toDouble(),
                divisions: largestFontStep,
                onChanged: (value) {
                  if (value.round() != step) onChanged(value.round());
                },
              ),
            ),
            button(s.larger, 23, step + 1),
          ],
        ),
      ],
    );
  }
}
