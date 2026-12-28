import 'dart:typed_data';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../app/strings.dart';
import '../app/theme.dart';
import '../home/phone_widgets.dart';

/// The lock screen as it will be, with a frame around the ayah that is
/// dragged, and resized from its corners.
class LockPreview extends StatelessWidget {
  const LockPreview({
    required this.aspect,
    required this.frame,
    required this.background,
    required this.text,
    required this.onDrag,
    required this.onDragEnd,
    this.dark = false,
    super.key,
  });

  /// The screen's height for its width.
  final double aspect;
  final LockFrame frame;
  final Uint8List? background;
  final Uint8List? text;

  /// The clock and the frame are dark, on a light background.
  final bool dark;
  final ValueChanged<LockFrame> onDrag;
  final ValueChanged<LockFrame> onDragEnd;

  static const _touch = 40.0;

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final ink = dark ? const Color(0xFF16201C) : Colors.white;
    final shadows = dark
        ? null
        : const [Shadow(color: Color(0x99000000), blurRadius: 6)];
    return AspectRatio(
      aspectRatio: 1 / aspect,
      child: LayoutBuilder(
        builder: (context, box) {
          final (w, h) = (box.maxWidth, box.maxHeight);
          final area = Rect.fromLTWH(
            frame.left * w,
            frame.top * h,
            frame.width * w,
            frame.height * h,
          );

          Widget corner({required bool left, required bool top}) {
            final at = Offset(
              left ? area.left : area.right,
              top ? area.top : area.bottom,
            );
            return Positioned(
              left: at.dx - _touch / 2,
              top: at.dy - _touch / 2,
              width: _touch,
              height: _touch,
              child: _Drag(
                onUpdate: (by) => onDrag(
                  frame.resized(
                    by.dx / w,
                    by.dy / h,
                    fromLeft: left,
                    fromTop: top,
                  ),
                ),
                onEnd: () => onDragEnd(frame),
                child: Center(
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: c.primary, width: 3),
                    ),
                  ),
                ),
              ),
            );
          }

          return ClipRRect(
            borderRadius: BorderRadius.circular(cardRadius),
            child: ColoredBox(
              color: c.field,
              // Left is left here, in both languages.
              child: Stack(
                textDirection: TextDirection.ltr,
                children: [
                  if (background case final background?)
                    Positioned.fill(
                      child: Image.memory(
                        background,
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                        excludeFromSemantics: true,
                        errorBuilder: (_, _, _) => const SizedBox(),
                      ),
                    ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: h * 0.1,
                    child: ExcludeSemantics(
                      child: Text(
                        '9:41',
                        textAlign: TextAlign.center,
                        textScaler: TextScaler.noScaling,
                        style: rubik(
                          w * 0.2,
                          weight: 600,
                          color: ink,
                        ).copyWith(shadows: shadows),
                      ),
                    ),
                  ),
                  Positioned.fromRect(
                    rect: area,
                    child: _Drag(
                      key: const Key('lock-frame'),
                      onUpdate: (by) =>
                          onDrag(frame.moved(by.dx / w, by.dy / h)),
                      onEnd: () => onDragEnd(frame),
                      child: CustomPaint(
                        foregroundPainter: _Dashes(ink),
                        child: switch (text) {
                          final text? => Image.memory(
                            text,
                            fit: BoxFit.fill,
                            gaplessPlayback: true,
                            semanticLabel: S.of(context).lockAyah,
                            errorBuilder: (_, _, _) => const SizedBox(),
                          ),
                          null => const SizedBox(),
                        },
                      ),
                    ),
                  ),
                  corner(left: true, top: true),
                  corner(left: false, top: true),
                  corner(left: true, top: false),
                  corner(left: false, top: false),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Takes the finger at once: the page under it does not scroll.
class _Drag extends StatelessWidget {
  const _Drag({
    required this.onUpdate,
    required this.onEnd,
    required this.child,
    super.key,
  });

  final ValueChanged<Offset> onUpdate;
  final VoidCallback onEnd;
  final Widget child;

  @override
  Widget build(BuildContext context) => RawGestureDetector(
    behavior: HitTestBehavior.opaque,
    gestures: {
      _EagerPan: GestureRecognizerFactoryWithHandlers<_EagerPan>(
        _EagerPan.new,
        (pan) => pan
          ..onUpdate = ((details) => onUpdate(details.delta))
          ..onEnd = (_) => onEnd(),
      ),
    },
    child: child,
  );
}

class _EagerPan extends PanGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

class _Dashes extends CustomPainter {
  const _Dashes(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2;
    void line(Offset from, Offset to) {
      final length = (to - from).distance;
      for (var at = 0.0; at < length; at += 7) {
        canvas.drawLine(
          Offset.lerp(from, to, at / length)!,
          Offset.lerp(from, to, ((at + 4) / length).clamp(0, 1))!,
          paint,
        );
      }
    }

    final box = Offset.zero & size;
    line(box.topLeft, box.topRight);
    line(box.topRight, box.bottomRight);
    line(box.bottomRight, box.bottomLeft);
    line(box.bottomLeft, box.topLeft);
  }

  @override
  bool shouldRepaint(_Dashes old) => old.color != color;
}
