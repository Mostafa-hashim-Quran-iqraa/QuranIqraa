import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';

/// One of a few, side by side.
class Segments<T> extends StatelessWidget {
  const Segments({
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
    this.icon,
    super.key,
  });

  final List<T> values;
  final T selected;
  final String Function(T value) label;
  final IconData Function(T value)? icon;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.field,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          for (final value in values)
            Expanded(
              child: Semantics(
                selected: value == selected,
                button: true,
                child: Material(
                  color: value == selected ? c.surface : Colors.transparent,
                  elevation: value == selected ? 1 : 0,
                  shadowColor: const Color(0x33000000),
                  borderRadius: BorderRadius.circular(12),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => onSelected(value),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 40),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (icon != null) ...[
                            Icon(
                              icon!(value),
                              size: 18,
                              color: value == selected ? c.primary : c.textSoft,
                            ),
                            const SizedBox(width: 6),
                          ],
                          Flexible(
                            child: Text(
                              label(value),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: rubik(
                                14,
                                weight: value == selected ? 600 : 400,
                                color: value == selected
                                    ? c.primary
                                    : c.textSoft,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A pill that filters, or picks one of many.
class PillChip extends StatelessWidget {
  const PillChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.leading,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? c.primarySoft : c.surface,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? c.primary : c.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (leading case final leading?) ...[
                  leading,
                  const SizedBox(width: 8),
                ],
                Text(
                  label,
                  style: rubik(
                    13,
                    weight: selected ? 600 : 400,
                    color: selected ? c.primary : c.textSoft,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A card that holds rows, with lines between them.
class RowsCard extends StatelessWidget {
  const RowsCard({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(cardRadius),
        side: BorderSide(color: c.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (i, child) in children.indexed) ...[
            if (i > 0) const Divider(indent: 16, endIndent: 16),
            child,
          ],
        ],
      ),
    );
  }
}

/// A row with a title, a hint under it, and something at its end.
class SettingRow extends StatelessWidget {
  const SettingRow({
    required this.title,
    this.hint,
    this.icon,
    this.trailing,
    this.onTap,
    this.enabled = true,
    super.key,
  });

  /// With a switch.
  SettingRow.toggle({
    required this.title,
    required bool value,
    required ValueChanged<bool> onChanged,
    this.hint,
    this.icon,
    super.key,
  }) : trailing = Switch(value: value, onChanged: onChanged),
       onTap = (() => onChanged(!value)),
       enabled = true;

  final String title;
  final String? hint;
  final IconData? icon;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return MergeSemantics(
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Opacity(
          opacity: enabled ? 1 : 0.55,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  if (icon case final icon?) ...[
                    Icon(icon, size: 22, color: c.primary),
                    const SizedBox(width: 14),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: rubik(15, weight: 500, color: c.text),
                        ),
                        if (hint case final hint?)
                          Text(hint, style: rubik(12.5, color: c.textSoft)),
                      ],
                    ),
                  ),
                  if (trailing case final trailing?) ...[
                    const SizedBox(width: 12),
                    trailing,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "قريبًا".
class SoonBadge extends StatelessWidget {
  const SoonBadge(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.goldSoft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(text, style: rubik(11.5, weight: 600, color: c.gold)),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {this.trailing, super.key});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(4, 20, 4, 8),
    child: Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: rubik(14, weight: 600, color: context.palette.textSoft),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// A number in the eight-pointed star of the Mushafs.
class StarNumber extends StatelessWidget {
  const StarNumber(this.number, {this.size = 42, super.key});

  final int number;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _Star(c.primaryLine, c.primarySoft),
        child: Center(
          child: Text(
            '$number',
            textScaler: TextScaler.noScaling,
            style: rubik(size * 0.31, weight: 600, color: c.primary, height: 1),
          ),
        ),
      ),
    );
  }
}

class _Star extends CustomPainter {
  const _Star(this.line, this.fill);

  final Color line;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final square = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset.zero,
        width: size.width * 0.72,
        height: size.width * 0.72,
      ),
      Radius.circular(size.width * 0.08),
    );
    final path = Path.combine(
      PathOperation.union,
      Path()..addRRect(square),
      (Path()..addRRect(square)).transform(
        Matrix4.rotationZ(0.7853981633974483).storage,
      ),
    ).shift(size.center(Offset.zero));
    canvas
      ..drawPath(path, Paint()..color = fill)
      ..drawPath(
        path,
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
  }

  @override
  bool shouldRepaint(_Star old) => old.line != line || old.fill != fill;
}

/// Replaces the message that is showing, if any.
void showMessage(BuildContext context, String text, {SnackBarAction? action}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        action: action,
        duration: const Duration(seconds: 3),
        persist: false,
      ),
    );
}

/// True when the reader agrees.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String action,
  String? hint,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(title),
        content: hint == null ? null : Text(hint),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

/// To the page before and the one after, of [count].
class PreviousNext extends StatelessWidget {
  const PreviousNext({
    required this.at,
    required this.count,
    required this.onGo,
    super.key,
  });

  final int at;
  final int count;
  final ValueChanged<int> onGo;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Row(
      spacing: 12,
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: at > 0 ? () => onGo(at - 1) : null,
            child: Text(s.previous),
          ),
        ),
        Expanded(
          child: FilledButton(
            onPressed: at + 1 < count ? () => onGo(at + 1) : null,
            child: Text(s.next),
          ),
        ),
      ],
    );
  }
}
