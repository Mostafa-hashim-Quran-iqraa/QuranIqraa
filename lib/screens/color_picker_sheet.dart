import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../widgets/app_sheet.dart';

/// Any colour, by three sliders. [onChanged] hears of each move, so the page
/// shows it; false when it was closed without "تم".
Future<bool> showColorPicker(
  BuildContext context, {
  required String title,
  required Color initial,
  required ValueChanged<Color> onChanged,
}) async =>
    await showAppSheet<bool>(
      context,
      title: title,
      clear: true,
      builder: (_) => _Picker(initial: initial, onChanged: onChanged),
    ) ??
    false;

class _Picker extends StatefulWidget {
  const _Picker({required this.initial, required this.onChanged});

  final Color initial;
  final ValueChanged<Color> onChanged;

  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  late HSVColor _color = HSVColor.fromColor(
    widget.initial.withValues(alpha: 1),
  );

  void _change(HSVColor color) {
    setState(() => _color = color);
    widget.onChanged(color.toColor());
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = context.palette;
    final color = _color.toColor();
    final hex = (color.toARGB32() & 0xFFFFFF)
        .toRadixString(16)
        .padLeft(6, '0')
        .toUpperCase();
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: c.line, width: 2),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '#$hex',
                textDirection: TextDirection.ltr,
                style: rubik(16, weight: 600, color: c.text),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _Track(
            label: s.hue,
            value: _color.hue / 360,
            colors: [
              for (var h = 0; h <= 360; h += 60)
                HSVColor.fromAHSV(1, h % 360, 1, 1).toColor(),
            ],
            onChanged: (v) => _change(_color.withHue(v * 360)),
          ),
          _Track(
            label: s.saturation,
            value: _color.saturation,
            colors: [
              _color.withSaturation(0).toColor(),
              _color.withSaturation(1).toColor(),
            ],
            onChanged: (v) => _change(_color.withSaturation(v)),
          ),
          _Track(
            label: s.brightness,
            value: _color.value,
            colors: [Colors.black, _color.withValue(1).toColor()],
            onChanged: (v) => _change(_color.withValue(v)),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(s.done),
          ),
        ],
      ),
    );
  }
}

class _Track extends StatelessWidget {
  const _Track({
    required this.label,
    required this.value,
    required this.colors,
    required this.onChanged,
  });

  final String label;
  final double value;
  final List<Color> colors;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      SizedBox(
        width: 76,
        child: Text(label, style: rubik(13, color: context.palette.textSoft)),
      ),
      Expanded(
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              height: 12,
              margin: const EdgeInsets.symmetric(horizontal: 18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                gradient: LinearGradient(
                  begin: AlignmentDirectional.centerStart,
                  end: AlignmentDirectional.centerEnd,
                  colors: colors,
                ),
              ),
            ),
            SliderTheme(
              data: const SliderThemeData(
                activeTrackColor: Colors.transparent,
                inactiveTrackColor: Colors.transparent,
                thumbColor: Colors.white,
                thumbShape: RoundSliderThumbShape(
                  enabledThumbRadius: 11,
                  elevation: 3,
                ),
              ),
              child: Semantics(
                label: label,
                child: Slider(value: value.clamp(0, 1), onChanged: onChanged),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
